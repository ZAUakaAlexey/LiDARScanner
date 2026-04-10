import Foundation
import ARKit

// Represents the current state of an AR scanning session
enum ScanState: Equatable {
    case idle
    case scanning
    case processing
    case completed
    case failed(String)

    static func == (lhs: ScanState, rhs: ScanState) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle),
             (.scanning, .scanning),
             (.processing, .processing),
             (.completed, .completed):
            return true
        case (.failed(let a), .failed(let b)):
            return a == b
        default:
            return false
        }
    }
}

// Holds all data collected during a scan
class ScanSession {
    let mode: ScanMode
    let startDate: Date
    var meshAnchors: [UUID: ARMeshAnchor] = [:]
    var endDate: Date?

    init(mode: ScanMode) {
        self.mode = mode
        self.startDate = Date()
    }

    var meshCount: Int {
        meshAnchors.count
    }

    // Estimated vertex count across all mesh anchors
    var totalVertexCount: Int {
        meshAnchors.values.reduce(0) { total, anchor in
            total + anchor.geometry.vertices.count
        }
    }

    var duration: TimeInterval {
        let end = endDate ?? Date()
        return end.timeIntervalSince(startDate)
    }

    // Generate a default filename based on mode and timestamp
    var defaultFilename: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HHmmss"
        let timestamp = formatter.string(from: startDate)
        return "\(mode.rawValue)_\(timestamp)"
    }
}
