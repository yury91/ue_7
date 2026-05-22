import Foundation

struct ExportSettings: Codable {
    var jpegQuality: Double = 0.92        // 0.0 – 1.0
    var destination: Destination = .subfolder
    var subfolderName: String = "JPEG"
    var namingSuffix: String = ""
    var namingPrefix: String = ""
    var preserveMetadata: Bool = true
    var colorSpace: ColorSpaceOption = .sRGB

    // Resolved output URL for a given source file and optional custom folder
    func outputURL(for source: URL, customFolder: URL? = nil) -> URL {
        let base: URL
        switch destination {
        case .sameFolder:
            base = source.deletingLastPathComponent()
        case .subfolder:
            base = source.deletingLastPathComponent().appending(path: subfolderName)
        case .custom:
            base = customFolder ?? source.deletingLastPathComponent()
        }
        let stem = source.deletingPathExtension().lastPathComponent
        let newName = namingPrefix + stem + namingSuffix + ".jpg"
        return base.appending(path: newName)
    }

    enum Destination: String, Codable, CaseIterable, Identifiable {
        case sameFolder = "SAME_FOLDER"
        case subfolder  = "SUBFOLDER"
        case custom     = "CUSTOM"

        var id: String { rawValue }
        var displayName: String {
            switch self {
            case .sameFolder: return "Same folder as RAW"
            case .subfolder:  return "Subfolder"
            case .custom:     return "Choose folder…"
            }
        }
    }

    enum ColorSpaceOption: String, Codable, CaseIterable, Identifiable {
        case sRGB       = "sRGB"
        case displayP3  = "Display P3"
        case adobeRGB   = "Adobe RGB (1998)"

        var id: String { rawValue }

        var cgColorSpaceName: CFString {
            switch self {
            case .sRGB:      return CGColorSpace.sRGB
            case .displayP3: return CGColorSpace.displayP3
            case .adobeRGB:  return CGColorSpace.adobeRGB1998
            }
        }
    }
}
