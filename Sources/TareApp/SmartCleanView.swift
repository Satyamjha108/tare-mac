import SwiftUI
import TareCore

struct SmartCleanView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 14) {
                // Header & search
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Smart Clean")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("Select items to move to Trash. Protected models and Keep List paths are locked.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(TareTheme.slate)
                    }
                    Spacer()
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(TareTheme.slate)
                            .font(.system(size: 12))
                        TextField("Filter by name or path...", text: $appState.searchQuery)
                            .textFieldStyle(.plain)
                            .font(.system(size: 12.5))
                            .foregroundStyle(.white)
                            .frame(width: 190)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 8).fill(TareTheme.surface))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(TareTheme.border, lineWidth: 1))
                }
                .padding(.horizontal, 24)
                .padding(.top, 22)

                // Category filter chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        FilterChip(title: "All", isSelected: appState.selectedCategoryFilter == nil) {
                            appState.selectedCategoryFilter = nil
                        }
                        ForEach(ScanCategory.allCases) { category in
                            let count = appState.items.filter { $0.category == category }.count
                            if count > 0 {
                                FilterChip(
                                    title: "\(category.shortTitle) (\(count))",
                                    color: TareTheme.color(for: category),
                                    isSelected: appState.selectedCategoryFilter == category
                                ) {
                                    appState.selectedCategoryFilter = (appState.selectedCategoryFilter == category) ? nil : category
                                }
                            }
                        }
                        Divider().frame(height: 18).padding(.horizontal, 2)
                        FilterChip(title: "Safe Only", color: TareTheme.emerald, isSelected: appState.riskFilter == .safe) {
                            appState.riskFilter = appState.riskFilter == .safe ? nil : .safe
                        }
                        FilterChip(title: "Review", color: TareTheme.amber, isSelected: appState.riskFilter == .review) {
                            appState.riskFilter = appState.riskFilter == .review ? nil : .review
                        }
                    }
                    .padding(.horizontal, 24)
                }

                // Quick selection buttons
                HStack(spacing: 12) {
                    Button("Select All Safe") { appState.selectSafeItems() }
                        .buttonStyle(.plain)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(TareTheme.emerald)
                    Button("Clear Selection") { appState.clearSelection() }
                        .buttonStyle(.plain)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(TareTheme.slate)
                    Spacer()
                    Text("\(appState.filteredItems.count) items shown")
                        .font(.system(size: 11))
                        .foregroundStyle(TareTheme.slate)
                }
                .padding(.horizontal, 24)

                // Results list
                if appState.filteredItems.isEmpty {
                    VStack(spacing: 10) {
                        Spacer()
                        Image(systemName: appState.isScanning ? "hourglass" : "checkmark.seal.fill")
                            .font(.system(size: 36))
                            .foregroundStyle(TareTheme.emerald.opacity(0.8))
                        Text(appState.isScanning ? "Scanning..." : "Nothing matching this filter")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                        Text("Your Mac looks squeaky clean here.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(TareTheme.slate)
                        Spacer()
                    }
                    .frame(maxWidth: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(appState.filteredItems) { item in
                                ScanItemRow(item: item)
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 96)
                    }
                }
            }

            // Floating bottom action bar
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(appState.selectedItems.count) selected · \(TareFormat.bytes(appState.selectedBytes))")
                        .font(.system(size: 13.5, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(appState.settings.allowPermanentDelete ? appState.deletionMode.label : "Moves items to Trash (reversible)")
                        .font(.system(size: 10.5))
                        .foregroundStyle(TareTheme.slate)
                }

                Spacer()

                Button {
                    appState.pendingDryRun = true
                    appState.performCleanup(dryRun: true)
                } label: {
                    Text("Dry Run")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 9).fill(TareTheme.surfaceElevated))
                        .overlay(RoundedRectangle(cornerRadius: 9).stroke(TareTheme.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .disabled(appState.selectedItems.isEmpty)

                Button {
                    appState.pendingDryRun = false
                    appState.showConfirmCleanSheet = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "trash.fill")
                            .font(.system(size: 12))
                        Text("Clean Selected")
                            .font(.system(size: 12.5, weight: .bold))
                    }
                    .foregroundStyle(TareTheme.background)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 9).fill(TareTheme.accentGradient))
                }
                .buttonStyle(.plain)
                .disabled(appState.selectedItems.isEmpty)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color(red: 0.08, green: 0.098, blue: 0.13).opacity(0.96))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(TareTheme.emerald.opacity(0.28), lineWidth: 1))
                    .shadow(color: .black.opacity(0.45), radius: 20, y: 8)
            )
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
        }
    }
}

private struct FilterChip: View {
    let title: String
    var color: Color = TareTheme.emerald
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11.5, weight: isSelected ? .bold : .medium))
                .foregroundStyle(isSelected ? TareTheme.background : .white.opacity(0.85))
                .padding(.horizontal, 11)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(isSelected ? color : TareTheme.surface)
                        .overlay(Capsule().stroke(isSelected ? Color.clear : TareTheme.border, lineWidth: 1))
                )
        }
        .buttonStyle(.plain)
    }
}

private struct ScanItemRow: View {
    @EnvironmentObject private var appState: AppState
    let item: ScanItem

    var body: some View {
        HStack(spacing: 12) {
            Button {
                appState.toggleSelection(for: item.id)
            } label: {
                Image(systemName: item.isSelectable
                      ? (item.isSelected ? "checkmark.circle.fill" : "circle")
                      : "lock.circle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(item.isSelectable
                                     ? (item.isSelected ? TareTheme.emerald : TareTheme.slate.opacity(0.6))
                                     : TareTheme.slate.opacity(0.5))
            }
            .buttonStyle(.plain)
            .disabled(!item.isSelectable)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(item.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    BadgePill(text: item.risk.label.uppercased(), color: TareTheme.color(for: item.risk))
                    ForEach(item.badges.prefix(2), id: \.self) { badge in
                        BadgePill(
                            text: badge.rawValue,
                            color: badge == .appRemoved || badge == .orphaned || badge == .duplicate ? TareTheme.coral : TareTheme.cyan
                        )
                    }
                }
                Text(item.subtitle)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(TareTheme.slate)
                    .lineLimit(1)
                Text(item.reason)
                    .font(.system(size: 11))
                    .foregroundStyle(TareTheme.slate.opacity(0.85))
                    .lineLimit(1)
            }

            Spacer(minLength: 10)

            VStack(alignment: .trailing, spacing: 3) {
                Text(TareFormat.bytes(item.sizeBytes))
                    .font(.system(size: 13.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                Text("\(TareFormat.shortRelativeDate(item.lastModified)) · \(item.fileCount) file\(item.fileCount == 1 ? "" : "s")")
                    .font(.system(size: 10))
                    .foregroundStyle(TareTheme.slate)
            }

            HStack(spacing: 6) {
                Button {
                    appState.revealInFinder(item.path)
                } label: {
                    Image(systemName: "folder")
                        .font(.system(size: 12))
                        .foregroundStyle(TareTheme.slate)
                        .padding(6)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.05)))
                }
                .buttonStyle(.plain)
                .help("Reveal in Finder")

                Button {
                    appState.pinToKeepList(item.path)
                } label: {
                    Image(systemName: "pin")
                        .font(.system(size: 12))
                        .foregroundStyle(item.badges.contains(.pinned) ? TareTheme.emerald : TareTheme.slate)
                        .padding(6)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.05)))
                }
                .buttonStyle(.plain)
                .help("Pin to Keep List (never delete)")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(TareTheme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(item.isSelected ? TareTheme.emerald.opacity(0.32) : TareTheme.border, lineWidth: 1)
                )
        )
    }
}

struct ConfirmCleanupSheet: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: 24))
                    .foregroundStyle(TareTheme.emerald)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Confirm Cleanup")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                    Text("\(appState.selectedItems.count) item(s) · \(TareFormat.bytes(appState.selectedBytes))")
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                }
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(appState.selectedItems.prefix(25)) { item in
                        HStack {
                            Text(item.title)
                                .font(.system(size: 12, weight: .medium))
                                .lineLimit(1)
                            Spacer()
                            Text(TareFormat.bytes(item.sizeBytes))
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundStyle(.secondary)
                        }
                    }
                    if appState.selectedItems.count > 25 {
                        Text("+ \(appState.selectedItems.count - 25) more items")
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .frame(maxHeight: 200)
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.04)))

            Text(appState.settings.allowPermanentDelete && appState.deletionMode == .permanent
                 ? "Permanent delete is enabled — these files will bypass Trash and cannot be recovered."
                 : "Items will be moved safely to macOS Trash and can be restored anytime.")
                .font(.system(size: 12))
                .foregroundStyle(appState.deletionMode == .permanent && appState.settings.allowPermanentDelete ? TareTheme.coral : TareTheme.emerald)

            HStack {
                Spacer()
                Button("Cancel") {
                    appState.showConfirmCleanSheet = false
                }
                Button(appState.deletionMode == .permanent && appState.settings.allowPermanentDelete ? "Delete Permanently" : "Move to Trash") {
                    appState.performCleanup(dryRun: false)
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(width: 460)
    }
}

struct CleanupResultSheet: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let report = appState.lastCleanupReport {
                HStack(spacing: 10) {
                    Image(systemName: report.wasDryRun ? "eye.circle.fill" : "checkmark.circle.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(report.wasDryRun ? TareTheme.cyan : TareTheme.emerald)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(report.wasDryRun ? "Dry Run Preview" : "Cleanup Complete")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                        Text("\(report.wasDryRun ? "Would free" : "Freed") \(TareFormat.bytes(report.freedBytes)) across \(report.cleanedItems.count) item(s)")
                            .font(.system(size: 12.5))
                            .foregroundStyle(.secondary)
                    }
                }

                if !report.failures.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Skipped / Protected (\(report.failures.count))")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(TareTheme.amber)
                        ForEach(report.failures.prefix(8)) { fail in
                            Text("• \(fail.title): \(fail.reason)")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 8).fill(TareTheme.amber.opacity(0.08)))
                }
            }

            HStack {
                Spacer()
                Button("Done") {
                    appState.showCleanupResultSheet = false
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(width: 430)
    }
}
