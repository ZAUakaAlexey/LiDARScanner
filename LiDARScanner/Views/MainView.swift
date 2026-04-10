import SwiftUI
import ARKit

// The app's main screen. Displays scan mode options and checks for LiDAR support.
//
// Navigation flow:
//   MainView -> ScanView (with selected mode) -> ExportView (sheet)
struct MainView: View {
    @State private var selectedMode: ScanMode?
    @State private var showLiDARAlert = false

    // Check if the device has a LiDAR scanner
    private var isLiDARAvailable: Bool {
        ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()

                // App header
                VStack(spacing: 8) {
                    Image(systemName: "sensor.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(.accent)

                    Text("LiDAR Scanner")
                        .font(.largeTitle)
                        .fontWeight(.bold)

                    Text("Scan rooms and objects in 3D")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                // Mode selection cards
                VStack(spacing: 16) {
                    ForEach(ScanMode.allCases) { mode in
                        NavigationLink(value: mode) {
                            ScanModeCard(mode: mode)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)

                Spacer()

                if !isLiDARAvailable {
                    Label(
                        "LiDAR sensor not detected on this device",
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .padding(.bottom, 8)
                }
            }
            .navigationDestination(for: ScanMode.self) { mode in
                ScanView(mode: mode)
            }
        }
        .onAppear {
            if !isLiDARAvailable {
                showLiDARAlert = true
            }
        }
        .alert("LiDAR Not Available", isPresented: $showLiDARAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("This app requires a device with a LiDAR scanner (iPhone 12 Pro or newer). Some features may not work on this device.")
        }
    }
}

#Preview {
    MainView()
}
