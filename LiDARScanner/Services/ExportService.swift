import Foundation
import ModelIO

// Handles exporting MDLAsset to various 3D file formats.
//
// ModelIO determines the export format based on the file extension:
// - ".usdz" -> USDZ (Apple's AR format)
// - ".obj"  -> Wavefront OBJ (universal 3D format)
struct ExportService {

    // Exports the given MDLAsset to a USDZ file.
    //
    // USDZ is Apple's preferred 3D format. Files can be:
    // - Previewed in AR Quick Look on iOS
    // - Opened in Reality Composer
    // - Used in RealityKit scenes
    //
    // Returns the file URL on success, nil on failure.
    static func exportToUSDZ(asset: MDLAsset, filename: String) -> URL? {
        let fileURL = FileManager.scanFileURL(name: filename, extension: "usdz")
        return exportAsset(asset, to: fileURL)
    }

    // Exports the given MDLAsset to an OBJ file.
    //
    // OBJ is a widely supported format that works with:
    // - Blender, Maya, 3ds Max
    // - Most 3D printing software
    // - Online 3D viewers
    //
    // Returns the file URL on success, nil on failure.
    static func exportToOBJ(asset: MDLAsset, filename: String) -> URL? {
        let fileURL = FileManager.scanFileURL(name: filename, extension: "obj")
        return exportAsset(asset, to: fileURL)
    }

    // Exports to the specified format
    static func export(asset: MDLAsset, filename: String, format: ExportFormat) -> URL? {
        switch format {
        case .usdz: return exportToUSDZ(asset: asset, filename: filename)
        case .obj: return exportToOBJ(asset: asset, filename: filename)
        }
    }

    // Internal export method that handles the actual ModelIO export call
    private static func exportAsset(_ asset: MDLAsset, to url: URL) -> URL? {
        // Remove existing file if present
        if FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.removeItem(at: url)
        }

        print("ExportService: exporting to \(url.lastPathComponent), asset has \(asset.count) objects")
        print("ExportService: canExport(\(url.pathExtension)) = \(MDLAsset.canExportFileExtension(url.pathExtension))")

        do {
            // MDLAsset.export determines format by file extension
            try asset.export(to: url)
            print("ExportService: export successful: \(url.lastPathComponent)")
            if let size = FileManager.fileSize(at: url) {
                print("ExportService: file size: \(FileManager.formattedFileSize(bytes: size))")
            }
            return url
        } catch {
            print("ExportService: export failed for \(url.lastPathComponent): \(error)")
            return nil
        }
    }

    // Checks if ModelIO can export to the specified format
    static func canExport(format: ExportFormat) -> Bool {
        let testURL = FileManager.scanFileURL(name: "test", extension: format.fileExtension)
        return MDLAsset.canExportFileExtension(testURL.pathExtension)
    }
}
