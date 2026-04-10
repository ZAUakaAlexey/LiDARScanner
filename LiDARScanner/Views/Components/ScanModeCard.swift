import SwiftUI

// A card component that displays a scan mode option on the main screen.
// Tapping the card navigates to the scan view in that mode.
struct ScanModeCard: View {
    let mode: ScanMode

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: mode.iconName)
                .font(.system(size: 48))
                .foregroundStyle(.accent)

            VStack(spacing: 6) {
                Text(mode.title)
                    .font(.title2)
                    .fontWeight(.semibold)

                Text(mode.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .padding(.horizontal, 16)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(.quaternary, lineWidth: 1)
        )
    }
}

#Preview {
    VStack(spacing: 16) {
        ScanModeCard(mode: .room)
        ScanModeCard(mode: .object)
    }
    .padding()
}
