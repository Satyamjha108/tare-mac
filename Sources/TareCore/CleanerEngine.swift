import Foundation

public struct CleanerEngine: Sendable {
    public let safety: SafetyGuard
    public let store: TareStore?

    public init(safety: SafetyGuard, store: TareStore? = nil) {
        self.safety = safety
        self.store = store
    }

    public func clean(
        items: [ScanItem],
        mode: DeletionMode = .trash,
        dryRun: Bool = false
    ) -> CleanupReport {
        let fm = FileManager.default
        var cleaned: [ScanItem] = []
        var failures: [CleanupFailure] = []
        var freedBytes: Int64 = 0

        for item in items {
            if item.risk == .protected || item.badges.contains(.pinned) {
                failures.append(CleanupFailure(
                    title: item.title,
                    path: item.path,
                    reason: "Item is protected and cannot be deleted."
                ))
                continue
            }

            let allowDownloadsFile = item.category == .downloads
            do {
                switch item.deletionKind {
                case .path, .ollamaOrphanBlob:
                    let validatedURL = try safety.validateDeletion(of: item.path, allowDirectDownloadsFile: allowDownloadsFile)
                    if item.deletionKind == .ollamaOrphanBlob {
                        // Re-verify blob is still unreferenced immediately before deleting (TOCTOU guard).
                        let modelsRoot = validatedURL.deletingLastPathComponent().deletingLastPathComponent()
                        let audit = OllamaAuditor.audit(modelsRoot: modelsRoot)
                        let stillOrphan = audit.orphanBlobs.contains { $0.path == validatedURL.path }
                        guard stillOrphan else {
                            failures.append(CleanupFailure(
                                title: item.title,
                                path: item.path,
                                reason: "Blob is now referenced by an Ollama manifest; skipped for safety."
                            ))
                            continue
                        }
                    }
                    guard fm.fileExists(atPath: validatedURL.path) else {
                        failures.append(CleanupFailure(title: item.title, path: item.path, reason: "Path no longer exists."))
                        continue
                    }
                    if !dryRun {
                        try removeItem(at: validatedURL, mode: mode, fileManager: fm)
                    }
                    cleaned.append(item)
                    freedBytes += item.sizeBytes

                case .ollamaManifest:
                    let validatedManifest = try safety.validateDeletion(of: item.path, allowDirectDownloadsFile: false)
                    let modelsRoot = Self.inferOllamaModelsRoot(fromManifestURL: validatedManifest)
                    // Re-audit right before removing to guarantee zero shared blobs are deleted.
                    let deletionPlan = OllamaAuditor.uniqueBlobURLsToDelete(
                        forManifestAt: validatedManifest,
                        modelsRoot: modelsRoot
                    )
                    guard fm.fileExists(atPath: validatedManifest.path) else {
                        failures.append(CleanupFailure(title: item.title, path: item.path, reason: "Manifest no longer exists."))
                        continue
                    }
                    // Validate every single target URL before deleting anything.
                    let validatedBlobs = try deletionPlan.blobs.map { try safety.validateDeletion(of: $0.path) }
                    let validatedMirror = try deletionPlan.manifestMirror.map { try safety.validateDeletion(of: $0.path) }

                    if !dryRun {
                        for blobURL in validatedBlobs {
                            if fm.fileExists(atPath: blobURL.path) {
                                try removeItem(at: blobURL, mode: mode, fileManager: fm)
                            }
                        }
                        if let mirrorURL = validatedMirror, fm.fileExists(atPath: mirrorURL.path) {
                            try removeItem(at: mirrorURL, mode: mode, fileManager: fm)
                        }
                        try removeItem(at: validatedManifest, mode: mode, fileManager: fm)
                        // Remove now-empty parent runner directory if applicable
                        let parent = validatedManifest.deletingLastPathComponent()
                        if let contents = try? fm.contentsOfDirectory(atPath: parent.path), contents.isEmpty {
                            try? fm.removeItem(at: parent)
                        }
                    }
                    cleaned.append(item)
                    freedBytes += item.sizeBytes
                }
            } catch {
                failures.append(CleanupFailure(
                    title: item.title,
                    path: item.path,
                    reason: error.localizedDescription
                ))
            }
        }

        let report = CleanupReport(
            mode: mode,
            wasDryRun: dryRun,
            cleanedItems: cleaned,
            failures: failures,
            freedBytes: freedBytes
        )

        if let store, !cleaned.isEmpty {
            let entry = CleanupHistoryEntry(
                mode: mode,
                wasDryRun: dryRun,
                cleanedCount: cleaned.count,
                freedBytes: freedBytes,
                failureCount: failures.count,
                itemTitles: cleaned.prefix(30).map(\.title)
            )
            try? store.appendHistory(entry)
        }

        return report
    }

    private func removeItem(at url: URL, mode: DeletionMode, fileManager: FileManager) throws {
        switch mode {
        case .trash:
            var resultingURL: NSURL?
            try fileManager.trashItem(at: url, resultingItemURL: &resultingURL)
        case .permanent:
            try fileManager.removeItem(at: url)
        }
    }

    private static func inferOllamaModelsRoot(fromManifestURL manifestURL: URL) -> URL {
        // Walk upward until we hit the `manifests` directory; its parent is `models/`.
        var current = manifestURL.deletingLastPathComponent()
        while current.path != "/" {
            if current.lastPathComponent == "manifests" {
                return current.deletingLastPathComponent()
            }
            current = current.deletingLastPathComponent()
        }
        return OllamaAuditor.defaultRoot()
    }
}
