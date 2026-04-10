import SwiftUI

// Overlay controls displayed on top of the AR camera view during scanning.
// Provides buttons to finish or cancel the scan.
struct ScanControlsView: View {
    let scanState: ScanState
    let onFinish: () -> Void
    let onCancel: () -> Void

    var body: some View {
        HStack(spacing: 24) {
            // Cancel button
            Button(action: onCancel) {
                Image(systemName: "xmark")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background(.ultraThinMaterial)
                    .clipShape(Circle())
            }

            // Finish scan button (large, centered)
            Button(action: onFinish) {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark")
                        .font(.title3)
                        .fontWeight(.bold)

                    Text("Finish Scan")
                        .font(.headline)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
                .background(scanState == .scanning ? Color.accentColor : Color.gray)
                .clipShape(Capsule())
            }
            .disabled(scanState != .scanning)
        }
    }
}

#Preview {
    ZStack {
        Color.black
        ScanControlsView(
            scanState: .scanning,
            onFinish: {},
            onCancel: {}
        )
    }
}
