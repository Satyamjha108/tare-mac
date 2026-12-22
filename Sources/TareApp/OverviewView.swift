import SwiftUI
import TareCore

struct OverviewView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Storage Overview")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text(appState.scanStatus)
                            .font(.system(size: 13))
                            .foregroundStyle(TareTheme.slate)
                    }
                    Spacer()
                    if appState.isScanning {
                        Button {
                            appState.cancelScan()
                        } label: {
                            HStack(spacing: 8) {
                                ProgressView()
                                    .controlSize(.small)
                                    .tint(.white)
                                Text("Cancel")
                                    .font(.system(size: 13, weight: .semibold))
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 9)
                            .background(RoundedRectangle(cornerRadius: 10).fill(TareTheme.surfaceElevated))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(TareTheme.border, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button {
                            appState.startScan()
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 12.5, weight: .bold))
                                Text("Smart Scan")
                                    .font(.system(size: 13, weight: .bold))
                            }
                            .foregroundStyle(TareTheme.background)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 9)
                            .background(RoundedRectangle(cornerRadius: 10).fill(TareTheme.accentGradient))
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Hero Card with Radial APFS Ring
                GlassCard(padding: 24) {
                    HStack(spacing: 28) {
                        DiskRingGauge(
                            usedFraction: appState.diskSnapshot.usedFraction,
                            reclaimableFraction: appState.diskSnapshot.totalBytes > 0
                                ? Double(appState.totalReclaimableBytes) / Double(appState.diskSnapshot.totalBytes)
                                : 0,
                            centerTitle: TareFormat.bytes(appState.totalReclaimableBytes),
                            centerSubtitle: appState.isScanning ? "scanning..." : "reclaimable"
                        )
                        .frame(width: 170, height: 170)

                        VStack(alignment: .leading, spacing: 14) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Subtract the dead weight.")
                                    .font(.system(size: 20, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                Text("Tare audits caches, rebuildable dev artifacts, orphaned VMs, and hidden Ollama duplicates — completely offline and Trash-first.")
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(TareTheme.slate)
                                    .fixedSize(horizontal: false, vertical: true)
                            }

                            HStack(spacing: 16) {
                                LegendStat(color: TareTheme.cyan, label: "Used", value: TareFormat.bytes(appState.diskSnapshot.usedBytes))
                                LegendStat(color: TareTheme.emerald, label: "Safe to Clean", value: TareFormat.bytes(appState.safeBytes))
                                LegendStat(color: TareTheme.amber, label: "Needs Review", value: TareFormat.bytes(appState.reviewBytes))
                                LegendStat(color: Color.white.opacity(0.2), label: "Free", value: TareFormat.bytes(appState.diskSnapshot.availableBytes))
                            }

                            HStack(spacing: 10) {
                                Button {
                                    appState.selectSafeItems()
                                    appState.selectedTab = .smartClean
                                } label: {
                                    Text("Review & Clean")
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundStyle(TareTheme.background)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 7)
                                        .background(RoundedRectangle(cornerRadius: 8).fill(TareTheme.emerald))
                                }
                                .buttonStyle(.plain)
                                .disabled(appState.items.isEmpty)

                                Button {
                                    appState.selectedTab = .spaceLens
                                    if appState.spaceLensNode == nil { appState.buildSpaceLens() }
                                } label: {
                                    Text("Open Space Lens")
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundStyle(.white.opacity(0.9))
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 7)
                                        .background(RoundedRectangle(cornerRadius: 8).fill(TareTheme.surfaceElevated))
                                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(TareTheme.border, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                }

                // 4 Live Metric Tiles
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 14),
                    GridItem(.flexible(), spacing: 14),
                    GridItem(.flexible(), spacing: 14),
                    GridItem(.flexible(), spacing: 14)
                ], spacing: 14) {
                    MetricTile(
                        title: "Safe to Clean",
                        value: TareFormat.bytes(appState.safeBytes),
                        subtitle: "\(appState.items.filter { $0.risk == .safe && $0.isSelectable }.count) items",
                        color: TareTheme.emerald,
                        symbol: "checkmark.shield.fill"
                    )
                    MetricTile(
                        title: "Needs Review",
                        value: TareFormat.bytes(appState.reviewBytes),
                        subtitle: "\(appState.items.filter { $0.risk == .review && $0.isSelectable }.count) items",
                        color: TareTheme.amber,
                        symbol: "eye.fill"
                    )
                    MetricTile(
                        title: "Protected / Kept",
                        value: TareFormat.bytes(appState.protectedBytes),
                        subtitle: "\(appState.settings.keepListPaths.count) pinned paths",
                        color: TareTheme.slate,
                        symbol: "lock.fill"
                    )
                    MetricTile(
                        title: "All-Time Freed",
                        value: TareFormat.bytes(appState.totalHistoricalFreed),
                        subtitle: "\(appState.history.filter { !$0.wasDryRun }.count) cleanups",
                        color: TareTheme.cyan,
                        symbol: "sparkles"
                    )
                }

                // Category Breakdown
                GlassCard {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("Reclaimable Breakdown")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Spacer()
                            if let when = appState.lastScannedAt {
                                Text("Last scan \(TareFormat.shortRelativeDate(when)) · \(String(format: "%.2fs", appState.lastScanDuration))")
                                    .font(.system(size: 11))
                                    .foregroundStyle(TareTheme.slate)
                            }
                        }

                        let maxBytes = max(1, ScanCategory.allCases.map { appState.bytes(for: $0) }.max() ?? 1)
                        VStack(spacing: 10) {
                            ForEach(ScanCategory.allCases) { category in
                                let bytes = appState.bytes(for: category)
                                let count = appState.items.filter { $0.category == category && $0.isSelectable }.count
                                Button {
                                    appState.selectedCategoryFilter = category
                                    appState.selectedTab = .smartClean
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: category.symbolName)
                                            .font(.system(size: 13))
                                            .foregroundStyle(TareTheme.color(for: category))
                                            .frame(width: 22)
                                        Text(category.title)
                                            .font(.system(size: 12.5, weight: .medium))
                                            .foregroundStyle(.white.opacity(0.9))
                                            .frame(width: 155, alignment: .leading)
                                        GeometryReader { geo in
                                            ZStack(alignment: .leading) {
                                                Capsule()
                                                    .fill(Color.white.opacity(0.06))
                                                Capsule()
                                                    .fill(TareTheme.color(for: category))
                                                    .frame(width: bytes > 0 ? max(8, geo.size.width * (Double(bytes) / Double(maxBytes))) : 0)
                                            }
                                        }
                                        .frame(height: 8)
                                        Text("\(count)")
                                            .font(.system(size: 11, design: .monospaced))
                                            .foregroundStyle(TareTheme.slate)
                                            .frame(width: 30, alignment: .trailing)
                                        Text(TareFormat.bytes(bytes))
                                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                            .foregroundStyle(bytes > 0 ? .white : TareTheme.slate.opacity(0.6))
                                            .frame(width: 82, alignment: .trailing)
                                    }
                                    .padding(.vertical, 3)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding(24)
        }
    }
}

private struct DiskRingGauge: View {
    let usedFraction: Double
    let reclaimableFraction: Double
    let centerTitle: String
    let centerSubtitle: String

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.08), lineWidth: 16)

            Circle()
                .trim(from: 0, to: min(1.0, usedFraction))
                .stroke(
                    TareTheme.cyan.opacity(0.75),
                    style: StrokeStyle(lineWidth: 16, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.6), value: usedFraction)

            if reclaimableFraction > 0 {
                let start = max(0, usedFraction - reclaimableFraction)
                Circle()
                    .trim(from: start, to: min(1.0, usedFraction))
                    .stroke(
                        TareTheme.emerald,
                        style: StrokeStyle(lineWidth: 16, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut(duration: 0.6), value: reclaimableFraction)
            }

            VStack(spacing: 3) {
                Text(centerTitle)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                Text(centerSubtitle)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(TareTheme.emerald)
            }
            .padding(.horizontal, 18)
        }
    }
}

private struct LegendStat: View {
    let color: Color
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 5) {
                Circle().fill(color).frame(width: 7, height: 7)
                Text(label)
                    .font(.system(size: 10.5))
                    .foregroundStyle(TareTheme.slate)
            }
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundStyle(.white)
        }
    }
}

private struct MetricTile: View {
    let title: String
    let value: String
    let subtitle: String
    let color: Color
    let symbol: String

    var body: some View {
        GlassCard(padding: 16) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: symbol)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(color)
                    Spacer()
                }
                Text(value)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.75)
                    .lineLimit(1)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                    Text(subtitle)
                        .font(.system(size: 10.5))
                        .foregroundStyle(TareTheme.slate)
                }
            }
        }
    }
}
