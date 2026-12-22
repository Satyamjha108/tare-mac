import Photos
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: PocketStore

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                PocketTheme.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 18) {
                        headerCard
                        categoryStrip
                        resultsSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 100)
                }

                if !store.selectedItems.isEmpty {
                    bottomActionBar
                }
            }
            .navigationTitle("Tare Pocket")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        store.requestAccessAndScan()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .foregroundStyle(PocketTheme.sky)
                    }
                    .disabled(store.isScanning)
                }
            }
        }
    }

    private var headerCard: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.08), lineWidth: 14)
                Circle()
                    .trim(from: 0, to: store.snapshot.usedFraction)
                    .stroke(
                        PocketTheme.accentGradient,
                        style: StrokeStyle(lineWidth: 14, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut(duration: 0.6), value: store.snapshot.usedFraction)

                VStack(spacing: 3) {
                    Text(PocketFormat.bytes(store.reclaimableBytes))
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("reviewable")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(PocketTheme.sky)
                }
            }
            .frame(width: 144, height: 144)

            VStack(spacing: 4) {
                Text("\(PocketFormat.bytes(store.snapshot.availableBytes)) free of \(PocketFormat.bytes(store.snapshot.totalBytes))")
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.9))
                Text(store.statusMessage)
                    .font(.system(size: 12))
                    .foregroundStyle(PocketTheme.slate)
                    .multilineTextAlignment(.center)
            }

            Button {
                store.requestAccessAndScan()
            } label: {
                HStack(spacing: 8) {
                    if store.isScanning {
                        ProgressView().tint(PocketTheme.background)
                    } else {
                        Image(systemName: "sparkles")
                    }
                    Text(store.isScanning ? "Scanning..." : "Smart Scan")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundStyle(PocketTheme.background)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 12).fill(PocketTheme.accentGradient))
            }
            .disabled(store.isScanning)

            HStack(spacing: 6) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(PocketTheme.sky)
                Text("100% on-device · Moves items to Recently Deleted (30-day undo)")
                    .font(.system(size: 10.5))
                    .foregroundStyle(PocketTheme.slate)
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(PocketTheme.surface)
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(PocketTheme.border, lineWidth: 1))
        )
    }

    private var categoryStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(title: "All", isSelected: store.selectedCategory == nil, color: PocketTheme.sky) {
                    store.selectedCategory = nil
                }
                ForEach(PocketCategory.allCases) { cat in
                    let count = store.items.filter { $0.category == cat }.count
                    if count > 0 {
                        chip(
                            title: "\(cat.title) (\(count))",
                            isSelected: store.selectedCategory == cat,
                            color: PocketTheme.color(for: cat)
                        ) {
                            store.selectedCategory = store.selectedCategory == cat ? nil : cat
                        }
                    }
                }
            }
        }
    }

    private func chip(title: String, isSelected: Bool, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(isSelected ? PocketTheme.background : .white.opacity(0.85))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(isSelected ? color : PocketTheme.surface))
                .overlay(Capsule().stroke(isSelected ? Color.clear : PocketTheme.border, lineWidth: 1))
        }
    }

    private var resultsSection: some View {
        LazyVStack(spacing: 10) {
            if store.filteredItems.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(PocketTheme.sky.opacity(0.8))
                    Text("iOS Sandbox Note")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                    Text("Apple prevents third-party apps from wiping other apps' private caches. Tare Pocket focuses on the biggest space you actually own: videos, screenshots, bursts, and duplicate candidates.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(PocketTheme.slate)
                        .multilineTextAlignment(.center)
                }
                .padding(18)
                .frame(maxWidth: .infinity)
                .background(RoundedRectangle(cornerRadius: 16).fill(PocketTheme.surface))
            } else {
                ForEach(store.filteredItems) { item in
                    Button {
                        store.toggle(item.id)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: item.isSelected ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 20))
                                .foregroundStyle(item.isSelected ? PocketTheme.sky : PocketTheme.slate.opacity(0.6))
                            AssetThumbnail(asset: item.asset)
                                .frame(width: 48, height: 48)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.title)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                Text(item.subtitle)
                                    .font(.system(size: 11))
                                    .foregroundStyle(PocketTheme.slate)
                                    .lineLimit(1)
                                Text(PocketFormat.shortDate(item.createdAt))
                                    .font(.system(size: 10))
                                    .foregroundStyle(PocketTheme.slate.opacity(0.75))
                            }
                            Spacer()
                            Text(PocketFormat.bytes(item.sizeBytes))
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundStyle(PocketTheme.color(for: item.category))
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(PocketTheme.surface)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(item.isSelected ? PocketTheme.sky.opacity(0.45) : PocketTheme.border, lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var bottomActionBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(store.selectedItems.count) selected")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                Text(PocketFormat.bytes(store.selectedBytes))
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(PocketTheme.sky)
            }
            Spacer()
            Button("Clear") { store.clearSelection() }
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(PocketTheme.slate)
                .padding(.trailing, 8)
            Button {
                store.moveSelectedToRecentlyDeleted()
            } label: {
                Text("Recently Deleted")
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(PocketTheme.background)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(RoundedRectangle(cornerRadius: 10).fill(PocketTheme.accentGradient))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(PocketTheme.surfaceElevated.opacity(0.97))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(PocketTheme.sky.opacity(0.35), lineWidth: 1))
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }
}

private struct AssetThumbnail: View {
    let asset: PHAsset
    @StateObject private var loader = ThumbnailLoader()

    var body: some View {
        Group {
            if let image = loader.image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                ZStack {
                    Color.white.opacity(0.06)
                    Image(systemName: asset.mediaType == .video ? "video.fill" : "photo")
                        .foregroundStyle(PocketTheme.slate)
                }
            }
        }
        .onAppear { loader.load(asset: asset) }
    }
}

@MainActor
private final class ThumbnailLoader: ObservableObject {
    @Published var image: UIImage?
    private var loaded = false

    func load(asset: PHAsset) {
        guard !loaded else { return }
        loaded = true
        let opts = PHImageRequestOptions()
        opts.deliveryMode = .opportunistic
        opts.isNetworkAccessAllowed = false
        PHImageManager.default().requestImage(
            for: asset,
            targetSize: CGSize(width: 120, height: 120),
            contentMode: .aspectFill,
            options: opts
        ) { img, _ in
            Task { @MainActor in
                self.image = img
            }
        }
    }
}
