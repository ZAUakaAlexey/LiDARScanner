import ARKit
import ModelIO
import MetalKit

// Converts ARKit mesh data (ARMeshAnchor) into ModelIO mesh objects (MDLMesh)
// that can be exported to standard 3D file formats.
struct ARMeshConverter {

    // Shared Metal device used for buffer allocation
    private static let metalDevice: MTLDevice? = MTLCreateSystemDefaultDevice()

    // Converts a single ARMeshAnchor into an MDLMesh, applying the anchor's transform.
    //
    // ARMeshAnchor contains raw geometry data from the LiDAR scanner:
    // - vertices: 3D positions of each point
    // - normals: surface direction at each point
    // - faces: triangles connecting the vertices
    //
    // We extract this data and create an MDLMesh that ModelIO can export.
    static func convert(anchor: ARMeshAnchor) -> MDLMesh? {
        guard let device = metalDevice else {
            print("Metal device not available")
            return nil
        }

        let geometry = anchor.geometry
        let allocator = MTKMeshBufferAllocator(device: device)
        let transform = anchor.transform

        // -- Extract vertices and apply the anchor's world transform --
        let vertexSource = geometry.vertices
        let vertexCount = vertexSource.count
        let vertexStride = vertexSource.stride
        let vertexBuffer = vertexSource.buffer

        var transformedVertices: [SIMD3<Float>] = []
        transformedVertices.reserveCapacity(vertexCount)

        let vertexPointer = vertexBuffer.contents()
        for i in 0..<vertexCount {
            let offset = i * vertexStride
            let rawVertex = vertexPointer.advanced(by: offset)
                .assumingMemoryBound(to: SIMD3<Float>.self)
                .pointee

            // Apply the anchor's 4x4 transform matrix to place the vertex in world coordinates
            let worldPos = transform * SIMD4<Float>(rawVertex.x, rawVertex.y, rawVertex.z, 1.0)
            transformedVertices.append(SIMD3<Float>(worldPos.x, worldPos.y, worldPos.z))
        }

        // -- Extract normals and rotate them by the anchor's transform --
        let normalSource = geometry.normals
        let normalStride = normalSource.stride
        let normalBuffer = normalSource.buffer

        var transformedNormals: [SIMD3<Float>] = []
        transformedNormals.reserveCapacity(vertexCount)

        // Extract the upper-left 3x3 rotation matrix from the 4x4 transform
        let rotation = simd_float3x3(
            SIMD3<Float>(transform.columns.0.x, transform.columns.0.y, transform.columns.0.z),
            SIMD3<Float>(transform.columns.1.x, transform.columns.1.y, transform.columns.1.z),
            SIMD3<Float>(transform.columns.2.x, transform.columns.2.y, transform.columns.2.z)
        )

        let normalPointer = normalBuffer.contents()
        for i in 0..<vertexCount {
            let offset = i * normalStride
            let rawNormal = normalPointer.advanced(by: offset)
                .assumingMemoryBound(to: SIMD3<Float>.self)
                .pointee

            let worldNormal = rotation * rawNormal
            transformedNormals.append(normalize(worldNormal))
        }

        // -- Extract face indices (triangles) --
        let faceElement = geometry.faces
        let faceCount = faceElement.count
        let indexBuffer = faceElement.buffer
        let bytesPerIndex = faceElement.bytesPerIndex

        var indices: [UInt32] = []
        indices.reserveCapacity(faceCount * 3) // 3 indices per triangle

        let indexPointer = indexBuffer.contents()
        for i in 0..<(faceCount * 3) {
            let offset = i * bytesPerIndex
            if bytesPerIndex == 4 {
                let index = indexPointer.advanced(by: offset)
                    .assumingMemoryBound(to: UInt32.self)
                    .pointee
                indices.append(index)
            } else {
                // 2-byte indices
                let index = indexPointer.advanced(by: offset)
                    .assumingMemoryBound(to: UInt16.self)
                    .pointee
                indices.append(UInt32(index))
            }
        }

        // -- Build MDLMesh from extracted data --
        let vertexData = Data(bytes: transformedVertices, count: vertexCount * MemoryLayout<SIMD3<Float>>.stride)
        let normalData = Data(bytes: transformedNormals, count: vertexCount * MemoryLayout<SIMD3<Float>>.stride)
        let indexData = Data(bytes: indices, count: indices.count * MemoryLayout<UInt32>.stride)

        let vertexMDLBuffer = allocator.newBuffer(with: vertexData, type: .vertex)
        let normalMDLBuffer = allocator.newBuffer(with: normalData, type: .vertex)
        let indexMDLBuffer = allocator.newBuffer(with: indexData, type: .index)

        // Describe the vertex layout: position + normal
        let vertexDescriptor = MDLVertexDescriptor()
        vertexDescriptor.attributes[0] = MDLVertexAttribute(
            name: MDLVertexAttributePosition,
            format: .float3,
            offset: 0,
            bufferIndex: 0
        )
        vertexDescriptor.attributes[1] = MDLVertexAttribute(
            name: MDLVertexAttributeNormal,
            format: .float3,
            offset: 0,
            bufferIndex: 1
        )
        vertexDescriptor.layouts[0] = MDLVertexBufferLayout(stride: MemoryLayout<SIMD3<Float>>.stride)
        vertexDescriptor.layouts[1] = MDLVertexBufferLayout(stride: MemoryLayout<SIMD3<Float>>.stride)

        let submesh = MDLSubmesh(
            indexBuffer: indexMDLBuffer,
            indexCount: indices.count,
            indexType: .uInt32,
            geometryType: .triangles,
            material: nil
        )

        let mesh = MDLMesh(
            vertexBuffers: [vertexMDLBuffer, normalMDLBuffer],
            vertexCount: vertexCount,
            descriptor: vertexDescriptor,
            submeshes: [submesh]
        )

        return mesh
    }
}
