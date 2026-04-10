import Foundation

extension FileManager {

    // Returns the app's dedicated directory for storing scans
    static var scansDirectory: URL {
        let documentsDir = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        ).first!

        let scansDir = documentsDir.appendingPathComponent("Scans", isDirectory: true)

        if !FileManager.default.fileExists(atPath: scansDir.path) {
            try? FileManager.default.createDirectory(
                at: scansDir,
                withIntermediateDirectories: true
            )
        }

        return scansDir
    }

    // Creates a unique file URL in the scans directory with the given name and extension
    static func scanFileURL(name: String, extension ext: String) -> URL {
        let filename = "\(name).\(ext)"
        return scansDirectory.appendingPathComponent(filename)
    }

    // Removes a previously exported scan file
    static func removeScanFile(at url: URL) -> Bool {
        do {
            try FileManager.default.removeItem(at: url)
            return true
        } catch {
            print("Failed to remove file at \(url): \(error.localizedDescription)")
            return false
        }
    }

    // Returns the size of a file in bytes, or nil if the file doesn't exist
    static func fileSize(at url: URL) -> Int64? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = attributes[.size] as? Int64 else {
            return nil
        }
        return size
    }

    // Formats a byte count into a human-readable string (e.g. "12.3 MB")
    static func formattedFileSize(bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
}
