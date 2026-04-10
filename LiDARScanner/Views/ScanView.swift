import SwiftUI
import UIKit

// The main scanning screen. Combines the AR camera view with overlay controls
// and status indicators. Handles the full scan lifecycle.
//
// Flow:
//   1. View appears -> scan starts automatically
//   2. User sees AR view with mesh wireframe
//   3. Status bar shows progress
//   4. User taps "Finish Scan" -> processing -> export sheet
struct ScanView: View {
    let mode: ScanMode

    @StateObject private var scanService: ARScanService
    @State private var showExportSheet = false
    @State private var showPreview = false
    @State private var showErrorAlert = false
    @State private var errorMessage = ""
    @State private var previewURL: URL?
    @State private var previewFormat: ExportFormat = .usdz
    @State private var isPreparingPreview = false
    @State private var previewError: String?
    @Environment(\.dismiss) private var dismiss

    private let meshProcessor = MeshProcessor()

    init(mode: ScanMode) {
        self.mode = mode
        _scanService = StateObject(wrappedValue: ARScanService(mode: mode))
    }

    var body: some View {
        ZStack {
            // AR camera feed with mesh wireframe overlay
            ARViewContainer(session: scanService.arSession)
                .ignoresSafeArea()

            // Dark gradient at top and bottom for readability
            VStack {
                LinearGradient(
                    colors: [.black.opacity(0.6), .clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 120)

                Spacer()

                LinearGradient(
                    colors: [.clear, .black.opacity(0.6)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 160)
            }
            .ignoresSafeArea()

            // UI overlay
            VStack {
                // Top: mode hint and status
                if scanService.scanState == .scanning {
                    VStack(spacing: 12) {
                        Text(mode.hint)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(.ultraThinMaterial)
                            .clipShape(Capsule())

                        StatusIndicator(
                            meshCount: scanService.meshAnchors.count,
                            vertexCount: totalVertexCount,
                            quality: scanService.meshQuality
                        )
                    }
                    .padding(.top, 60)
                }

                Spacer()

                // Processing indicator
                if scanService.scanState == .processing {
                    VStack(spacing: 12) {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(1.2)
                        Text("Processing mesh data...")
                            .font(.subheadline)
                            .foregroundStyle(.white)
                    }
                    .padding(24)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }

                // Completed state: show result summary and action buttons
                if scanService.scanState == .completed {
                    VStack(spacing: 20) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(.green)

                        Text("Scan Complete")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundStyle(.white)

                        HStack(spacing: 24) {
                            VStack(spacing: 4) {
                                Text("\(scanService.meshAnchors.count)")
                                    .font(.title3)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.white)
                                Text("Meshes")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.7))
                            }
                            VStack(spacing: 4) {
                                Text(formattedVertexCount)
                                    .font(.title3)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.white)
                                Text("Vertices")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.7))
                            }
                        }

                        if isPreparingPreview {
                            ProgressView("Preparing preview...")
                                .tint(.white)
                                .foregroundStyle(.white)
                        } else if let error = previewError {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                    }
                    .padding(32)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                }

                Spacer()

                // Bottom controls
                if scanService.scanState == .scanning {
                    ScanControlsView(
                        scanState: scanService.scanState,
                        onFinish: finishScan,
                        onCancel: cancelScan
                    )
                    .padding(.bottom, 40)
                }

                if scanService.scanState == .completed {
                    VStack(spacing: 12) {
                        // Preview button - view the model before deciding
                        Button(action: {
                            if previewURL != nil {
                                openPreview()
                            } else if !isPreparingPreview {
                                preparePreview()
                            }
                        }) {
                            Label(
                                previewURL != nil ? "View 3D Model" :
                                    isPreparingPreview ? "Preparing..." :
                                    previewError != nil ? "Retry Preview" : "Preparing...",
                                systemImage: previewURL != nil ? "cube" :
                                    previewError != nil ? "arrow.counterclockwise" : "cube"
                            )
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(previewURL != nil ? Color.accentColor :
                                    previewError != nil ? Color.orange : Color.gray)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .disabled(isPreparingPreview)

                        // Export to share
                        Button(action: { showExportSheet = true }) {
                            Label("Export File", systemImage: "square.and.arrow.up")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(.ultraThinMaterial)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }

                        // Rescan or go back
                        HStack(spacing: 12) {
                            Button(action: rescan) {
                                Label("Rescan", systemImage: "arrow.counterclockwise")
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.8))
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(.ultraThinMaterial)
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                            }

                            Button(action: { dismiss() }) {
                                Label("Home", systemImage: "house")
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.8))
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(.ultraThinMaterial)
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 40)
                }
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            scanService.startScan()
            triggerHaptic(.medium)
        }
        .onChange(of: scanService.scanState) { _, newState in
            switch newState {
            case .completed:
                triggerHaptic(.heavy)
                preparePreview()
            case .failed(let message):
                errorMessage = message
                showErrorAlert = true
            default:
                break
            }
        }
        .sheet(isPresented: $showExportSheet) {
            ExportView(scanService: scanService)
        }
        .fullScreenCover(isPresented: $showPreview) {
            if let url = previewURL {
                ModelPreviewView(fileURL: url, format: previewFormat)
            }
        }
        .alert("Scan Error", isPresented: $showErrorAlert) {
            Button("OK") { dismiss() }
        } message: {
            Text(errorMessage)
        }
    }

    private var totalVertexCount: Int {
        scanService.meshAnchors.values.reduce(0) { $0 + $1.geometry.vertices.count }
    }

    private var formattedVertexCount: String {
        let count = totalVertexCount
        if count > 1_000_000 {
            return String(format: "%.1fM", Float(count) / 1_000_000)
        } else if count > 1_000 {
            return String(format: "%.1fK", Float(count) / 1_000)
        }
        return "\(count)"
    }

    private func finishScan() {
        triggerHaptic(.light)
        scanService.finishScan()
    }

    private func cancelScan() {
        scanService.cancelScan()
        dismiss()
    }

    // Generates a temporary file so the user can preview the scan result.
    // Mesh conversion uses Metal buffers that must be accessed on the main thread,
    // so we convert first, then export.
    private func preparePreview() {
        isPreparingPreview = true
        previewError = nil
        previewFormat = .usdz

        print("ScanView: preparePreview started, anchors count: \(scanService.meshAnchors.count)")

        // Step 1: Convert mesh anchors to MDLAsset on main thread (Metal requirement)
        let asset = meshProcessor.combineAnchors(scanService.meshAnchors)

        guard let asset else {
            print("ScanView: combineAnchors returned nil")
            isPreparingPreview = false
            previewError = "Failed to process mesh data (\(scanService.meshAnchors.count) anchors)."
            return
        }

        print("ScanView: MDLAsset ready with \(asset.count) objects")

        // Step 2: Try USDZ first, fall back to OBJ
        if let url = ExportService.exportToUSDZ(asset: asset, filename: "_preview_temp") {
            previewURL = url
            previewFormat = .usdz
            isPreparingPreview = false
            print("ScanView: USDZ preview ready")
        } else if let url = ExportService.exportToOBJ(asset: asset, filename: "_preview_temp") {
            previewURL = url
            previewFormat = .obj
            isPreparingPreview = false
            print("ScanView: OBJ preview ready (USDZ failed)")
        } else {
            isPreparingPreview = false
            previewError = "Export failed. Try rescan with more coverage."
            print("ScanView: both USDZ and OBJ export failed")
        }
    }

    private func openPreview() {
        guard previewURL != nil else { return }
        showPreview = true
    }

    private func rescan() {
        // Clean up temp preview file
        if let url = previewURL { _ = FileManager.removeScanFile(at: url) }
        previewURL = nil
        scanService.cancelScan()
        scanService.startScan()
        triggerHaptic(.medium)
    }

    private func triggerHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
}
