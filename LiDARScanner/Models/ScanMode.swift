import Foundation

// Defines the two scanning modes available in the app
enum ScanMode: String, CaseIterable, Identifiable {
    case room
    case object

    var id: String { rawValue }

    var title: String {
        switch self {
        case .room: return "Room Scan"
        case .object: return "Object Scan"
        }
    }

    var subtitle: String {
        switch self {
        case .room: return "Scan an entire room or space"
        case .object: return "Scan a single object"
        }
    }

    var iconName: String {
        switch self {
        case .room: return "house.fill"
        case .object: return "cube.fill"
        }
    }

    var hint: String {
        switch self {
        case .room: return "Walk slowly around the room"
        case .object: return "Walk in a circle around the object"
        }
    }
}
