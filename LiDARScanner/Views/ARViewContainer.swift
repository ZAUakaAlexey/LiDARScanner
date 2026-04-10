import SwiftUI
import RealityKit
import ARKit

// Wraps a RealityKit ARView for use in SwiftUI via UIViewRepresentable.
//
// UIViewRepresentable is a protocol that lets you embed UIKit views (like ARView)
// inside SwiftUI. It requires two methods:
//   - makeUIView: create the view once
//   - updateUIView: update it when SwiftUI state changes
struct ARViewContainer: UIViewRepresentable {
    let session: ARSession

    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)

        // Use the shared ARSession from ARScanService so mesh data flows
        // to our delegate (ARScanService) while the view renders the camera feed
        arView.session = session

        // Show the mesh wireframe overlay so users can see what's being scanned.
        // This draws colored lines on top of detected surfaces.
        arView.debugOptions = [.showSceneUnderstanding]

        // Disable unnecessary rendering features for better performance
        arView.renderOptions = [
            .disablePersonOcclusion,
            .disableMotionBlur
        ]

        // Auto-focus for sharper depth readings
        arView.environment.sceneUnderstanding.options = [
            .receivesLighting,
            .occlusion,
            .physics
        ]

        return arView
    }

    func updateUIView(_ uiView: ARView, context: Context) {
        // ARView updates itself automatically via the shared ARSession.
        // No manual updates needed here.
    }
}
