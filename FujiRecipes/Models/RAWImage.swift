import Foundation
import CoreGraphics

struct RAWImage: Identifiable, Hashable {
    let id: UUID
    let url: URL
    var filename: String { url.deletingPathExtension().lastPathComponent }
    var displayName: String { url.lastPathComponent }

    var thumbnail: CGImage?
    var metadata: ImageMetadata?
    var loadingState: LoadingState = .idle

    init(url: URL) {
        self.id = UUID()
        self.url = url
    }

    static func == (lhs: RAWImage, rhs: RAWImage) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

enum LoadingState: Equatable {
    case idle
    case loading
    case ready
    case failed(String)
}

struct ImageMetadata {
    var cameraModel: String?
    var lensModel: String?
    var focalLength: Double?
    var aperture: Double?
    var shutterSpeed: Double?
    var iso: Int?
    var dateTaken: Date?
    var pixelWidth: Int = 0
    var pixelHeight: Int = 0

    var dimensionString: String {
        guard pixelWidth > 0 && pixelHeight > 0 else { return "" }
        let mp = Double(pixelWidth * pixelHeight) / 1_000_000
        return String(format: "%d × %d (%.1f MP)", pixelWidth, pixelHeight, mp)
    }

    var exposureString: String {
        var parts: [String] = []
        if let f = aperture { parts.append(String(format: "f/%.1f", f)) }
        if let s = shutterSpeed {
            if s >= 1 {
                parts.append(String(format: "%.0fs", s))
            } else {
                parts.append("1/\(Int(1 / s))s")
            }
        }
        if let iso { parts.append("ISO \(iso)") }
        if let fl = focalLength { parts.append(String(format: "%.0fmm", fl)) }
        return parts.joined(separator: "  ")
    }
}
