import Foundation
import Photos
import SwiftUI

@MainActor
final class PocketStore: ObservableObject {
    @Published var snapshot: PocketStorageSnapshot = .current()
    @Published var items: [PocketItem] = []
    @Published var selectedCategory: PocketCategory?
    @Published var authorizationStatus: PHAuthorizationStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    @Published var isScanning: Bool = false
    @Published var statusMessage: String = "Tap Scan to analyze your iPhone storage"
    @Published var lastFreedBytes: Int64 = 0

    var reclaimableBytes: Int64 {
        items.reduce(0) { $0 + $1.sizeBytes }
    }

    var selectedItems: [PocketItem] {
        items.filter { $0.isSelected }
    }

    var selectedBytes: Int64 {
        selectedItems.reduce(0) { $0 + $1.sizeBytes }
    }

    var filteredItems: [PocketItem] {
        guard let cat = selectedCategory else { return items }
        return items.filter { $0.category == cat }
    }

    func bytes(for category: PocketCategory) -> Int64 {
        items.filter { $0.category == category }.reduce(0) { $0 + $1.sizeBytes }
    }

    func requestAccessAndScan() {
        Task {
            let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
            authorizationStatus = status
            guard status == .authorized || status == .limited else {
                statusMessage = "Photo access is needed to scan media on-device."
                return
            }
            await runScan()
        }
    }

    func runScan() async {
        isScanning = true
        statusMessage = "Scanning Photo Library strictly on-device..."
        snapshot = .current()

        let discovered = await Task.detached(priority: .userInitiated) {
            PhotoLibraryScanner.scanAll()
        }.value

        items = discovered
        isScanning = false
        statusMessage = discovered.isEmpty
            ? "No heavy media items found."
            : "Found \(PocketFormat.bytes(reclaimableBytes)) across \(discovered.count) item(s)"
    }

    func toggle(_ id: String) {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        items[idx].isSelected.toggle()
    }

    func clearSelection() {
        for idx in items.indices { items[idx].isSelected = false }
    }

    /// Uses Apple's official PHAssetChangeRequest.deleteAssets — moves media to "Recently Deleted" (30-day reversible).
    func moveSelectedToRecentlyDeleted() {
        let targets = selectedItems
        guard !targets.isEmpty else { return }
        let assets = targets.map(\.asset)
        let bytes = targets.reduce(0) { $0 + $1.sizeBytes }
        let ids = Set(targets.map(\.id))

        PHPhotoLibrary.shared().performChanges({
            PHAssetChangeRequest.deleteAssets(assets as NSFastEnumeration)
        }) { success, error in
            Task { @MainActor in
                if success {
                    self.items.removeAll { ids.contains($0.id) }
                    self.lastFreedBytes += bytes
                    self.snapshot = .current()
                    self.statusMessage = "Moved \(targets.count) item(s) (\(PocketFormat.bytes(bytes))) to Recently Deleted."
                } else {
                    self.statusMessage = error?.localizedDescription ?? "Deletion cancelled."
                }
            }
        }
    }
}

enum PhotoLibraryScanner {
    static func scanAll(largeVideoThreshold: Int64 = 25 * 1024 * 1024) -> [PocketItem] {
        var results: [PocketItem] = []
        var seenIDs = Set<String>()

        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        let allAssets = PHAsset.fetchAssets(with: options)

        var duplicateBuckets: [String: [PHAsset]] = [:]

        allAssets.enumerateObjects { asset, _, _ in
            let resources = PHAssetResource.assetResources(for: asset)
            let size = resources.reduce(Int64(0)) { partial, res in
                let raw = (res.value(forKey: "fileSize") as? NSNumber)?.int64Value ?? 0
                return partial + max(0, raw)
            }

            if asset.mediaType == .video && size >= largeVideoThreshold {
                let isScreenRecording = asset.mediaSubtypes.contains(.videoHighFrameRate) == false &&
                    resources.contains { $0.originalFilename.lowercased().contains("rpreplay") }
                let category: PocketCategory = isScreenRecording ? .screenRecordings : .largeVideos
                if seenIDs.insert(asset.localIdentifier).inserted {
                    results.append(PocketItem(
                        id: asset.localIdentifier,
                        asset: asset,
                        title: resources.first?.originalFilename ?? "Video",
                        subtitle: "\(Int(asset.duration.rounded()))s · \(asset.pixelWidth)×\(asset.pixelHeight)",
                        sizeBytes: size,
                        category: category,
                        createdAt: asset.creationDate,
                        isSelected: false
                    ))
                }
            } else if asset.mediaSubtypes.contains(.photoScreenshot) {
                if seenIDs.insert(asset.localIdentifier).inserted {
                    results.append(PocketItem(
                        id: asset.localIdentifier,
                        asset: asset,
                        title: resources.first?.originalFilename ?? "Screenshot",
                        subtitle: "\(asset.pixelWidth)×\(asset.pixelHeight)",
                        sizeBytes: size,
                        category: .screenshots,
                        createdAt: asset.creationDate,
                        isSelected: false
                    ))
                }
            } else if asset.representsBurst {
                if seenIDs.insert(asset.localIdentifier).inserted {
                    results.append(PocketItem(
                        id: asset.localIdentifier,
                        asset: asset,
                        title: resources.first?.originalFilename ?? "Burst Photo",
                        subtitle: "Burst sequence",
                        sizeBytes: size,
                        category: .bursts,
                        createdAt: asset.creationDate,
                        isSelected: false
                    ))
                }
            }

            if size > 512_000 {
                let key = "\(asset.mediaType.rawValue)-\(asset.pixelWidth)x\(asset.pixelHeight)-\(size)"
                duplicateBuckets[key, default: []].append(asset)
            }
        }

        // Surface duplicate candidates (keep newest, flag older copies).
        for (_, group) in duplicateBuckets where group.count >= 2 {
            let sorted = group.sorted { ($0.creationDate ?? .distantPast) > ($1.creationDate ?? .distantPast) }
            for dup in sorted.dropFirst() where seenIDs.insert(dup.localIdentifier).inserted {
                let resources = PHAssetResource.assetResources(for: dup)
                let size = resources.reduce(Int64(0)) { partial, res in
                    let raw = (res.value(forKey: "fileSize") as? NSNumber)?.int64Value ?? 0
                    return partial + max(0, raw)
                }
                results.append(PocketItem(
                    id: dup.localIdentifier,
                    asset: dup,
                    title: resources.first?.originalFilename ?? "Duplicate Candidate",
                    subtitle: "Matches dimensions & file size of a newer item",
                    sizeBytes: size,
                    category: .duplicateCandidates,
                    createdAt: dup.creationDate,
                    isSelected: false
                ))
            }
        }

        return results.sorted { $0.sizeBytes > $1.sizeBytes }
    }
}
