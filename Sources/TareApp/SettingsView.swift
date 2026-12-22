import AppKit
import SwiftUI
import TareCore

struct SettingsView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Keep List & History")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Pin active VMs, wallpaper folders, or projects so Tare can never touch them — even indirectly.")
                        .font(.system(size: 12.5))
                        .foregroundStyle(TareTheme.slate)
                }

                // Keep List
                GlassCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label("Protected Keep List", systemImage: "pin.fill")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Spacer()
                            Button {
                                if let path = pickFolder() {
                                    appState.pinToKeepList(path)
                                }
                            } label: {
                                Label("Add Folder", systemImage: "plus")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(TareTheme.background)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(TareTheme.emerald))
                            }
                            .buttonStyle(.plain)
                        }

                        if appState.settings.keepListPaths.isEmpty {
                            Text("No pinned paths yet. Use the pin icon on any scan item or add a folder above (e.g., ~/Downloads or an active MuMu VM).")
                                .font(.system(size: 12))
                                .foregroundStyle(TareTheme.slate)
                        } else {
                            ForEach(appState.settings.keepListPaths, id: \.self) { path in
                                HStack {
                                    Image(systemName: "lock.fill")
                                        .font(.system(size: 11))
                                        .foregroundStyle(TareTheme.emerald)
                                    Text(TareFormat.abbreviatedPath(path))
                                        .font(.system(size: 12, design: .monospaced))
                                        .foregroundStyle(.white)
                                    Spacer()
                                    Button {
                                        appState.removeFromKeepList(path)
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundStyle(TareTheme.slate)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                }

                // Project Scan Roots
                GlassCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label("Project Scan Roots", systemImage: "folder.badge.gearshape")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Spacer()
                            Button {
                                if let path = pickFolder() {
                                    appState.addProjectRoot(path)
                                }
                            } label: {
                                Label("Add Root", systemImage: "plus")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(TareTheme.surfaceElevated))
                            }
                            .buttonStyle(.plain)
                        }

                        ForEach(appState.settings.projectScanRoots, id: \.self) { root in
                            HStack {
                                Text(TareFormat.abbreviatedPath(root))
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundStyle(.white)
                                Spacer()
                                Button {
                                    appState.removeProjectRoot(root)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 11))
                                        .foregroundStyle(TareTheme.slate)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 3)
                        }
                    }
                }

                // Safety controls
                GlassCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Deletion Safety", systemImage: "shield.checkered")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)

                        Toggle(isOn: Binding(
                            get: { appState.settings.allowPermanentDelete },
                            set: { newVal in
                                appState.settings.allowPermanentDelete = newVal
                                if !newVal { appState.deletionMode = .trash }
                                appState.persistSettings()
                            }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Allow Permanent Delete (Bypass Trash)")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(.white)
                                Text("Off by default. Trash-first ensures you can always Put Back accidental deletions.")
                                    .font(.system(size: 11))
                                    .foregroundStyle(TareTheme.slate)
                            }
                        }
                        .tint(TareTheme.coral)

                        if appState.settings.allowPermanentDelete {
                            Picker("Default Mode", selection: Binding(
                                get: { appState.deletionMode },
                                set: {
                                    appState.deletionMode = $0
                                    appState.settings.defaultDeletionMode = $0
                                    appState.persistSettings()
                                }
                            )) {
                                ForEach(DeletionMode.allCases, id: \.self) { mode in
                                    Text(mode.label).tag(mode)
                                }
                            }
                            .pickerStyle(.segmented)
                        }
                    }
                }

                // History
                GlassCard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label("Cleanup History", systemImage: "clock.arrow.circlepath")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Spacer()
                            Text("All-time freed: \(TareFormat.bytes(appState.totalHistoricalFreed))")
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundStyle(TareTheme.emerald)
                        }

                        if appState.history.isEmpty {
                            Text("No cleanups recorded yet.")
                                .font(.system(size: 12))
                                .foregroundStyle(TareTheme.slate)
                        } else {
                            ForEach(appState.history.prefix(20)) { entry in
                                HStack {
                                    BadgePill(
                                        text: entry.wasDryRun ? "DRY RUN" : (entry.mode == .trash ? "TRASH" : "PERMANENT"),
                                        color: entry.wasDryRun ? TareTheme.cyan : (entry.mode == .trash ? TareTheme.emerald : TareTheme.coral)
                                    )
                                    Text("\(entry.cleanedCount) item(s)")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundStyle(.white)
                                    Text("· \(TareFormat.shortRelativeDate(entry.timestamp))")
                                        .font(.system(size: 11))
                                        .foregroundStyle(TareTheme.slate)
                                    Spacer()
                                    Text(TareFormat.bytes(entry.freedBytes))
                                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                                        .foregroundStyle(.white)
                                }
                                .padding(.vertical, 3)
                            }
                        }
                    }
                }
            }
            .padding(24)
        }
    }

    private func pickFolder() -> String? {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = "Select"
        return panel.runModal() == .OK ? panel.url?.path : nil
    }
}
