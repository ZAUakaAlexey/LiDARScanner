import Foundation

// Supported 3D file export formats
enum ExportFormat: String, CaseIterable, Identifiable {
    case usdz
    case obj

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .usdz: return "USDZ"
        case .obj: return "OBJ"
        }
    }

    var fileExtension: String {
        rawValue
    }

    var description: String {
        switch self {
        case .usdz: return "Apple's 3D format. Open in AR Quick Look, Reality Composer."
        case .obj: return "Universal 3D format. Import into Blender, Maya, 3ds Max."
        }
    }

    var mimeType: String {
        switch self {
        case .usdz: return "model/vnd.usdz+zip"
        case .obj: return "model/obj"
        }
    }
}
