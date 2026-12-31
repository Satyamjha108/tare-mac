import AppKit
import SwiftUI
import TareCore

@main
struct TareApp: App {
    @StateObject private var appState = AppState()

    init() {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    var body: some Scene {
        WindowGroup("Tare") {
            MainContentView()
                .environmentObject(appState)
                .frame(minWidth: 1020, minHeight: 680)
                .background(TareWindowConfigurator())
                .tareClearWindowContainer()
        }
        .windowStyle(.hiddenTitleBar)

        MenuBarExtra("Tare", systemImage: "scalemass.fill") {
            VStack(alignment: .leading, spacing: 6) {
                Text("Tare Storage Monitor")
                    .font(.headline)
                Divider()
                Text("Free: \(TareFormat.bytes(appState.diskSnapshot.availableBytes))")
                Text("Used: \(TareFormat.bytes(appState.diskSnapshot.usedBytes)) / \(TareFormat.bytes(appState.diskSnapshot.totalBytes))")
                if appState.lastScannedAt != nil {
                    Text("Reclaimable: \(TareFormat.bytes(appState.totalReclaimableBytes))")
                }
                Divider()
                Button("Open Tare") {
                    NSApplication.shared.activate(ignoringOtherApps: true)
                }
                Button("Run Smart Scan") {
                    NSApplication.shared.activate(ignoringOtherApps: true)
                    appState.startScan()
                }
                Divider()
                Button("Quit Tare") {
                    NSApplication.shared.terminate(nil)
                }
            }
            .padding(6)
        }
    }
}

struct MainContentView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        NavigationSplitView {
            SidebarView()
                .navigationSplitViewColumnWidth(min: 224, ideal: 242, max: 274)
        } detail: {
            ZStack {
                TareVisualEffectView(material: .underWindowBackground, blendingMode: .behindWindow, state: .active)
                    .ignoresSafeArea()
                RadialGradient(
                    colors: [TareTheme.emerald.opacity(0.11), Color.clear],
                    center: .topTrailing,
                    startRadius: 30,
                    endRadius: 560
                )
                .ignoresSafeArea()
                switch appState.selectedTab {
                case .overview:
                    OverviewView()
                case .smartClean:
                    SmartCleanView()
                case .aiAuditor:
                    AIAuditorView()
                case .spaceLens:
                    SpaceLensView()
                case .settings:
                    SettingsView()
                }
            }
        }
        .background(Color.clear)
        .sheet(isPresented: $appState.showConfirmCleanSheet) {
            ConfirmCleanupSheet()
                .environmentObject(appState)
        }
        .sheet(isPresented: $appState.showCleanupResultSheet) {
            CleanupResultSheet()
                .environmentObject(appState)
        }
        .onAppear {
            if appState.lastScannedAt == nil && !appState.isScanning {
                appState.startScan()
            }
        }
    }
}
