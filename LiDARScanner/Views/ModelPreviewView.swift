import SwiftUI
import QuickLook
import SceneKit

// Full-screen 3D model preview using Quick Look (USDZ) or SceneKit (OBJ).
//
// Quick Look gives the best experience for USDZ:
// - Pinch to zoom, drag to rotate
// - "View in AR" button to place the model in real space
//
// For OBJ files we fall back to a SceneKit view with manual camera controls.
struct ModelPreviewView: View {
    let fileURL: URL
    let format: ExportFormat
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                switch format {
                case .usdz:
                    // Quick Look handles USDZ natively with AR support
                    QuickLookPreview(url: fileURL)
                        .ignoresSafeArea()
                case .obj:
                    // SceneKit viewer for OBJ files
                    SceneKitPreview(url: fileURL)
                }
            }
            .navigationTitle("Preview")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Quick Look wrapper for USDZ files

// Wraps QLPreviewController from UIKit for use in SwiftUI.
// QLPreviewController is Apple's built-in viewer for documents and 3D models.
struct QuickLookPreview: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> QLPreviewController {
        let controller = QLPreviewController()
        controller.dataSource = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: QLPreviewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(url: url)
    }

    class Coordinator: NSObject, QLPreviewControllerDataSource {
        let url: URL

        init(url: URL) {
            self.url = url
        }

        func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }

        func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
            url as QLPreviewItem
        }
    }
}

// MARK: - SceneKit viewer for OBJ files

// Displays a 3D model using SceneKit. Supports:
// - Drag to rotate
// - Pinch to zoom
// - Auto-camera positioning to frame the model
struct SceneKitPreview: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> SCNView {
        let scnView = SCNView()
        scnView.backgroundColor = .black
        scnView.allowsCameraControl = true // built-in rotate/zoom gestures
        scnView.autoenablesDefaultLighting = true
        scnView.antialiasingMode = .multisampling4X

        // Load the OBJ file as a SceneKit scene
        if let scene = try? SCNScene(url: url) {
            scnView.scene = scene

            // Frame the camera to show the entire model
            let cameraNode = SCNNode()
            cameraNode.camera = SCNCamera()
            scene.rootNode.addChildNode(cameraNode)

            // Calculate bounding box and position camera to see the whole model
            let (minBound, maxBound) = scene.rootNode.boundingBox
            let center = SCNVector3(
                (minBound.x + maxBound.x) / 2,
                (minBound.y + maxBound.y) / 2,
                (minBound.z + maxBound.z) / 2
            )
            let size = SCNVector3(
                maxBound.x - minBound.x,
                maxBound.y - minBound.y,
                maxBound.z - minBound.z
            )
            let maxDimension = max(size.x, max(size.y, size.z))

            cameraNode.position = SCNVector3(
                center.x,
                center.y,
                center.z + maxDimension * 2
            )
            cameraNode.look(at: center)
            scnView.pointOfView = cameraNode
        }

        return scnView
    }

    func updateUIView(_ uiView: SCNView, context: Context) {}
}
