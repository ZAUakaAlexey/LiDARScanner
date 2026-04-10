import SwiftUI

// Presented as a sheet after scanning completes.
// Lets the user choose an export format (USDZ or OBJ) and share the file.
struct ExportView: View {
    let scanService: ARScanService

    @State private var selectedFormat: ExportFormat = .usdz
    @State private var isExporting = false
    @State private var exportedFileURL: URL?
    @State private var exportError: String?
    @State private var showPreview = false
    @Environment(\.dismiss) private var dismiss

    private let meshProcessor = MeshProcessor()

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // Scan summary
                scanSummary

                Divider()

                // Format selection
                VStack(alignment: .leading, spacing: 12) {
                    Text("Export Format")
                        .font(.headline)

                    ForEach(ExportFormat.allCases) { format in
                        formatOption(format)
                    }
                }

                Spacer()

                // Export button
                if isExporting {
                    ProgressView("Exporting...")
                        .padding()
                } else if let fileURL = exportedFileURL {
                    // File exported successfully - show preview and share buttons
                    VStack(spacing: 12) {
                        Label("Export complete", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .font(.headline)

                        if let size = FileManager.fileSize(at: fileURL) {
                            Text("File size: \(FileManager.formattedFileSize(bytes: size))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        // Preview 3D model on device
                        Button(action: { showPreview = true }) {
                            Label("View 3D Model", systemImage: "cube")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.accentColor)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }

                        ShareLink(item: fileURL) {
                            Label("Share File", systemImage: "square.and.arrow.up")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.accentColor.opacity(0.15))
                                .foregroundStyle(.accent)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                } else {
                    Button(action: exportScan) {
                        Text("Export")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.accentColor)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }

                // Error display
                if let error = exportError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
            }
            .padding()
            .navigationTitle("Export Scan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .fullScreenCover(isPresented: $showPreview) {
                if let fileURL = exportedFileURL {
                    ModelPreviewView(fileURL: fileURL, format: selectedFormat)
                }
            }
        }
    }

    // MARK: - Subviews

    private var scanSummary: some View {
        VStack(spacing: 8) {
            HStack {
                Label(scanService.mode.title, systemImage: scanService.mode.iconName)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
            }

            HStack(spacing: 24) {
                summaryItem(
                    value: "\(scanService.meshAnchors.count)",
                    label: "Meshes"
                )
                summaryItem(
                    value: formattedVertexCount,
                    label: "Vertices"
                )
                if let session = scanService.scanSession {
                    summaryItem(
                        value: formattedDuration(session.duration),
                        label: "Duration"
                    )
                }
            }
        }
    }

    private func summaryItem(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title2)
                .fontWeight(.semibold)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func formatOption(_ format: ExportFormat) -> some View {
        Button {
            selectedFormat = format
            // Reset export state when changing format
            exportedFileURL = nil
            exportError = nil
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(format.displayName)
                        .font(.body)
                        .fontWeight(.medium)
                    Text(format.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if selectedFormat == format {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.accent)
                }
            }
            .padding(12)
            .background(selectedFormat == format ? Color.accentColor.opacity(0.1) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(selectedFormat == format ? Color.accentColor : Color.gray.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Export Logic

    private func exportScan() {
        guard !isExporting else { return }
        isExporting = true
        exportError = nil

        Task {
            // Process mesh anchors into MDLAsset on background thread
            guard let asset = await meshProcessor.processAsync(anchors: scanService.meshAnchors) else {
                await MainActor.run {
                    exportError = "Failed to process mesh data. The scan may be incomplete."
                    isExporting = false
                }
                return
            }

            // Export to selected format
            let filename = scanService.scanSession?.defaultFilename ?? "scan"
            let fileURL = ExportService.export(
                asset: asset,
                filename: filename,
                format: selectedFormat
            )

            await MainActor.run {
                if let url = fileURL {
                    exportedFileURL = url
                } else {
                    exportError = "Export failed. Please try a different format."
                }
                isExporting = false
            }
        }
    }

    // MARK: - Formatting

    private var formattedVertexCount: String {
        let count = scanService.meshAnchors.values.reduce(0) { $0 + $1.geometry.vertices.count }
        if count > 1_000_000 {
            return String(format: "%.1fM", Float(count) / 1_000_000)
        } else if count > 1_000 {
            return String(format: "%.1fK", Float(count) / 1_000)
        }
        return "\(count)"
    }

    private func formattedDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
