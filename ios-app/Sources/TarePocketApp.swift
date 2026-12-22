import Photos
import SwiftUI

@main
struct TarePocketApp: App {
    @StateObject private var store = PocketStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
