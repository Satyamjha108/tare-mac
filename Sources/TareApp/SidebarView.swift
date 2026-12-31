import SwiftUI
import TareCore

struct SidebarView: View {
    @EnvironmentObject private var appState: AppState
    @Namespace private var tabNS

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Brand header
            HStack(spacing: 10) {
                TareJewelIcon(
                    symbol: "scalemass.fill",
                    topColor: Color(red: 0.25, green: 0.90, blue: 0.56),
                    bottomColor: Color(red: 0.04, green: 0.62, blue: 0.42),
                    size: 32
                )
                VStack(alignment: .leading, spacing: 1) {
                    Text("Tare")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                    Text("macOS Cleaner")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 20)
            .padding(.bottom, 16)

            // Navigation items with System-Settings jewel icon tiles
            VStack(spacing: 4) {
                ForEach(NavigationTab.allCases) { tab in
                    SidebarRow(
                        tab: tab,
                        isSelected: appState.selectedTab == tab,
                        badgeText: badgeValue(for: tab),
                        namespace: tabNS
                    ) {
                        withAnimation(.snappy(duration: 0.22)) {
                            appState.selectedTab = tab
                        }
                        if tab == .spaceLens && appState.spaceLensNode == nil && !appState.isBuildingLens {
                            appState.buildSpaceLens()
                        }
                    }
                }
            }
            .padding(.horizontal, 10)

            Spacer()

            // Compact live glass disk widget
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Macintosh HD")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.primary)
                    Spacer()
                    Text("\(Int((appState.diskSnapshot.usedFraction * 100).rounded()))%")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(TareTheme.emerald)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.12))
                        Capsule()
                            .fill(TareTheme.accentGradient)
                            .frame(width: max(6, geo.size.width * appState.diskSnapshot.usedFraction))
                    }
                }
                .frame(height: 6)

                HStack {
                    Text("\(TareFormat.bytes(appState.diskSnapshot.availableBytes)) free")
                        .font(.system(size: 10.5, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(TareFormat.bytes(appState.diskSnapshot.totalBytes))
                        .font(.system(size: 10.5, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(.tertiary)
                }

                HStack(spacing: 5) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 9.5))
                        .foregroundStyle(TareTheme.emerald)
                    Text("100% offline · Trash-first")
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 2)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white.opacity(0.07))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [.white.opacity(0.22), .white.opacity(0.05)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.5
                            )
                    )
            )
            .padding(12)
        }
        .background(
            TareVisualEffectView(material: .sidebar, blendingMode: .behindWindow, state: .active)
                .ignoresSafeArea()
        )
    }

    private func badgeValue(for tab: NavigationTab) -> String? {
        switch tab {
        case .smartClean:
            return appState.totalReclaimableBytes > 0 ? TareFormat.bytes(appState.totalReclaimableBytes) : nil
        case .aiAuditor:
            return appState.ollamaAudit.reclaimableBytes > 0 ? TareFormat.bytes(appState.ollamaAudit.reclaimableBytes) : nil
        default:
            return nil
        }
    }
}

private struct SidebarRow: View {
    let tab: NavigationTab
    let isSelected: Bool
    let badgeText: String?
    let namespace: Namespace.ID
    let action: () -> Void

    private var jewelTop: Color {
        switch tab {
        case .overview: return Color(red: 0.30, green: 0.62, blue: 1.00)
        case .smartClean: return Color(red: 0.25, green: 0.90, blue: 0.56)
        case .aiAuditor: return Color(red: 0.74, green: 0.52, blue: 1.00)
        case .spaceLens: return Color(red: 0.30, green: 0.80, blue: 0.96)
        case .settings: return Color(red: 0.98, green: 0.72, blue: 0.22)
        }
    }

    private var jewelBottom: Color {
        switch tab {
        case .overview: return Color(red: 0.14, green: 0.38, blue: 0.90)
        case .smartClean: return Color(red: 0.04, green: 0.62, blue: 0.42)
        case .aiAuditor: return Color(red: 0.48, green: 0.28, blue: 0.90)
        case .spaceLens: return Color(red: 0.06, green: 0.56, blue: 0.78)
        case .settings: return Color(red: 0.84, green: 0.46, blue: 0.04)
        }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                TareJewelIcon(
                    symbol: tab.symbolName,
                    topColor: jewelTop,
                    bottomColor: jewelBottom,
                    size: 24
                )
                Text(tab.title)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? .primary : .secondary)
                Spacer()
                if let badgeText {
                    Text(badgeText)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(isSelected ? TareTheme.emerald : .secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.white.opacity(0.08)))
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6.5)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(jewelTop.opacity(0.18))
                        .overlay(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [.white.opacity(0.24), jewelTop.opacity(0.26)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 0.5
                                )
                        )
                        .matchedGeometryEffect(id: "tare-sidebar-active", in: namespace)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
