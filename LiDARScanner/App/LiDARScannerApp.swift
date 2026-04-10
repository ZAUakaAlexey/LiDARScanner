import SwiftUI

// Entry point for the LiDAR Scanner app.
// Uses SwiftUI App lifecycle (no AppDelegate needed).
@main
struct LiDARScannerApp: App {
    var body: some Scene {
        WindowGroup {
            MainView()
                .preferredColorScheme(.dark)
        }
    }
}
