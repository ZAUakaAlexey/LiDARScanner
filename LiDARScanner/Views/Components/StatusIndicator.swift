import SwiftUI

// Displays real-time scanning status: mesh count, vertex count, and quality level.
// The quality indicator changes color from red to green as scan quality improves.
struct StatusIndicator: View {
    let meshCount: Int
    let vertexCount: Int
    let quality: Float

    var body: some View {
        HStack(spacing: 16) {
            // Mesh count
            statusItem(
                icon: "square.grid.3x3.topleft.filled",
                value: "\(meshCount)",
                label: "Meshes"
            )

            Divider()
                .frame(height: 32)

            // Vertex count
            statusItem(
                icon: "circle.dotted",
                value: formattedVertexCount,
                label: "Vertices"
            )

            Divider()
                .frame(height: 32)

            // Quality level
            HStack(spacing: 6) {
                Circle()
                    .fill(qualityColor)
                    .frame(width: 10, height: 10)

                VStack(alignment: .leading, spacing: 2) {
                    Text(qualityLabel)
                        .font(.caption)
                        .fontWeight(.medium)
                    Text("Quality")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
    }

    private func statusItem(icon: String, value: String, label: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.caption)
                    .fontWeight(.medium)
                Text(label)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var formattedVertexCount: String {
        if vertexCount > 1_000_000 {
            return String(format: "%.1fM", Float(vertexCount) / 1_000_000)
        } else if vertexCount > 1_000 {
            return String(format: "%.1fK", Float(vertexCount) / 1_000)
        }
        return "\(vertexCount)"
    }

    private var qualityColor: Color {
        switch quality {
        case 0.0..<0.3: return .red
        case 0.3..<0.6: return .orange
        case 0.6..<0.8: return .yellow
        default: return .green
        }
    }

    private var qualityLabel: String {
        switch quality {
        case 0.0..<0.3: return "Low"
        case 0.3..<0.6: return "Fair"
        case 0.6..<0.8: return "Good"
        default: return "Great"
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        StatusIndicator(meshCount: 5, vertexCount: 12000, quality: 0.2)
        StatusIndicator(meshCount: 15, vertexCount: 85000, quality: 0.5)
        StatusIndicator(meshCount: 30, vertexCount: 150000, quality: 0.85)
    }
    .padding()
    .background(.black)
}
