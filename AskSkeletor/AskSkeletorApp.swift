import SwiftUI

@main
struct AskSkeletorApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.hiddenTitleBar)  // Hide the title bar
        .windowToolbarStyle(.unified)  // Unified toolbar appearance
        .defaultSize(width: 800, height: 800)

        Settings {
            SettingsView()
        }
    }
}
