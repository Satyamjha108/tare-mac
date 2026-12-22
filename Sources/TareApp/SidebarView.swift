import SwiftUI
import TareCore

struct SidebarView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Brand header
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(TareTheme.accentGradient)
                        .frame(width: 32, height: 32)
                    Image(systemName: "scalemass.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(TareTheme.background)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("Tare")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("macOS Cleaner")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(TareTheme.slate)
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 18)

            // Navigation items
            VStack(spacing: 4) {
                ForEach(NavigationTab.allCases) { tab in
                    SidebarRow(
                        tab: tab,
                        isSelected: appState.selectedTab == tab,
                        badgeText: badgeValue(for: tab)
                    ) {
                        appState.selectedTab = tab
                        if tab == .spaceLens && appState.spaceLensNode == nil && !appState.isBuildingLens {
                            appState.buildSpaceLens()
                        }
                    }
                }
            }
            .padding(.horizontal, 10)

            Spacer()

            // Compact live disk widget
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Macintosh HD")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                    Spacer()
                    Text("\(Int((appState.diskSnapshot.usedFraction * 100).rounded()))%")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(TareTheme.emerald)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.08))
                        Capsule()
                            .fill(TareTheme.accentGradient)
                            .frame(width: max(6, geo.size.width * appState.diskSnapshot.usedFraction))
                    }
                }
                .frame(height: 6)

                HStack {
                    Text("\(TareFormat.bytes(appState.diskSnapshot.availableBytes)) free")
                        .font(.system(size: 10.5))
                        .foregroundStyle(TareTheme.slate)
                    Spacer()
                    Text(TareFormat.bytes(appState.diskSnapshot.totalBytes))
                        .font(.system(size: 10.5))
                        .foregroundStyle(TareTheme.slate.opacity(0.75))
                }

                HStack(spacing: 4) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(TareTheme.emerald)
                    Text("100% offline · Trash-first")
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(TareTheme.slate.opacity(0.85))
                }
                .padding(.top, 2)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(TareTheme.surface)
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(TareTheme.border, lineWidth: 1))
            )
            .padding(12)
        }
        .background(Color(red: 0.043, green: 0.052, blue: 0.071))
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
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: tab.symbolName)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(isSelected ? TareTheme.emerald : TareTheme.slate)
                    .frame(width: 20)
                Text(tab.title)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? .white : .white.opacity(0.75))
                Spacer()
                if let badgeText {
                    Text(badgeText)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(isSelected ? TareTheme.emerald : TareTheme.slate)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.white.opacity(0.06)))
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(isSelected ? TareTheme.surfaceElevated : Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .stroke(isSelected ? TareTheme.emerald.opacity(0.28) : Color.clear, lineWidth: 1)
                    )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
