import Foundation
import ARKit
import Combine

// Manages the AR scanning session, collecting mesh data from the LiDAR sensor.
// This is the core service that drives the scanning process.
//
// Usage:
//   1. Create the service with a ScanMode
//   2. Call startScan() to begin collecting mesh data
//   3. Observe scanState and meshAnchors for UI updates
//   4. Call finishScan() to stop scanning and prepare for export
class ARScanService: NSObject, ObservableObject {

    // Current scanning state
    @Published var scanState: ScanState = .idle

    // All mesh anchors collected during the scan, keyed by anchor UUID
    @Published var meshAnchors: [UUID: ARMeshAnchor] = [:]

    // Estimated scan quality from 0.0 to 1.0
    @Published var meshQuality: Float = 0.0

    // The underlying ARKit session
    let arSession = ARSession()

    // Scanning mode (room or object)
    let mode: ScanMode

    // Holds the scan session data
    private(set) var scanSession: ScanSession?

    init(mode: ScanMode) {
        self.mode = mode
        super.init()
        arSession.delegate = self
    }

    // MARK: - Session Configuration

    // Creates the AR configuration based on the selected scan mode.
    // Room mode enables scene classification (walls, floors, etc.) and plane detection.
    // Object mode uses plain mesh reconstruction for finer detail.
    private func makeConfiguration() -> ARWorldTrackingConfiguration {
        let config = ARWorldTrackingConfiguration()

        // Both modes need scene reconstruction (mesh from LiDAR)
        switch mode {
        case .room:
            // meshWithClassification tags mesh faces as floor, wall, ceiling, etc.
            config.sceneReconstruction = .meshWithClassification
            config.planeDetection = [.horizontal, .vertical]
        case .object:
            config.sceneReconstruction = .mesh
            config.planeDetection = []
        }

        // Enable auto-focus for better depth data
        if ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth) {
            config.frameSemantics.insert(.sceneDepth)
        }

        config.environmentTexturing = .automatic

        return config
    }

    // MARK: - Scan Control

    func startScan() {
        guard scanState == .idle else { return }

        scanSession = ScanSession(mode: mode)
        meshAnchors.removeAll()
        meshQuality = 0.0

        let config = makeConfiguration()
        arSession.run(config, options: [.removeExistingAnchors, .resetTracking])
        scanState = .scanning
    }

    func finishScan() {
        guard scanState == .scanning else { return }

        scanState = .processing
        scanSession?.endDate = Date()
        scanSession?.meshAnchors = meshAnchors
        arSession.pause()
        scanState = .completed
    }

    func cancelScan() {
        arSession.pause()
        meshAnchors.removeAll()
        scanSession = nil
        scanState = .idle
    }

    // MARK: - Quality Estimation

    // Estimates scan quality based on mesh count and vertex density
    private func updateQuality() {
        let anchorCount = Float(meshAnchors.count)
        let totalVertices = meshAnchors.values.reduce(0) { $0 + $1.geometry.vertices.count }

        // Simple heuristic: more anchors and vertices = higher quality
        // Room mode typically has more anchors, object mode fewer but denser
        let maxExpectedAnchors: Float = mode == .room ? 50.0 : 20.0
        let maxExpectedVertices: Float = mode == .room ? 200_000 : 100_000

        let anchorScore = min(anchorCount / maxExpectedAnchors, 1.0)
        let vertexScore = min(Float(totalVertices) / maxExpectedVertices, 1.0)

        meshQuality = (anchorScore * 0.3 + vertexScore * 0.7)
    }
}

// MARK: - ARSessionDelegate

extension ARScanService: ARSessionDelegate {

    // Called when ARKit adds new anchors to the scene.
    // Mesh anchors are created as the LiDAR scans new areas.
    func session(_ session: ARSession, didAdd anchors: [ARAnchor]) {
        guard scanState == .scanning else { return }

        for anchor in anchors {
            if let meshAnchor = anchor as? ARMeshAnchor {
                meshAnchors[meshAnchor.identifier] = meshAnchor
            }
        }
        updateQuality()
    }

    // Called when existing anchors are updated (mesh refined with more data).
    // As the user moves around, previously scanned areas get more detail.
    func session(_ session: ARSession, didUpdate anchors: [ARAnchor]) {
        guard scanState == .scanning else { return }

        for anchor in anchors {
            if let meshAnchor = anchor as? ARMeshAnchor {
                meshAnchors[meshAnchor.identifier] = meshAnchor
            }
        }
        updateQuality()
    }

    // Called when anchors are removed from the scene
    func session(_ session: ARSession, didRemove anchors: [ARAnchor]) {
        for anchor in anchors {
            meshAnchors.removeValue(forKey: anchor.identifier)
        }
        updateQuality()
    }

    // Handle session errors
    func session(_ session: ARSession, didFailWithError error: Error) {
        scanState = .failed(error.localizedDescription)
    }

    // Session was interrupted (e.g. phone call, app backgrounded)
    func sessionWasInterrupted(_ session: ARSession) {
        if scanState == .scanning {
            scanState = .failed("Scan interrupted. Please try again.")
        }
    }
}
