import ARKit
import ModelIO
import MetalKit

// Combines multiple ARMeshAnchors into a single MDLAsset ready for export.
//
// When scanning, ARKit produces many separate mesh chunks (ARMeshAnchor).
// This service converts each chunk into an MDLMesh using ARMeshConverter,
// then combines them into one MDLAsset that can be exported as USDZ or OBJ.
struct MeshProcessor {

    // Converts all mesh anchors from a scan session into a single MDLAsset.
    // This runs on a background thread to avoid blocking the UI.
    //
    // Parameters:
    //   - anchors: Dictionary of mesh anchors collected during the scan
    //
    // Returns: An MDLAsset containing all meshes, or nil if conversion fails
    func combineAnchors(_ anchors: [UUID: ARMeshAnchor]) -> MDLAsset? {
        guard !anchors.isEmpty else {
            print("No mesh anchors to process")
            return nil
        }

        let asset = MDLAsset()

        for (_, anchor) in anchors {
            if let mesh = ARMeshConverter.convert(anchor: anchor) {
                asset.add(mesh)
            }
        }

        // Verify we actually got some meshes
        guard asset.count > 0 else {
            print("Failed to convert any mesh anchors")
            return nil
        }

        return asset
    }

    // Async wrapper that processes mesh data on a detached background task.
    // Call this from the main thread -- it won't block the UI.
    func processAsync(anchors: [UUID: ARMeshAnchor]) async -> MDLAsset? {
        await Task.detached(priority: .userInitiated) {
            self.combineAnchors(anchors)
        }.value
    }
}
