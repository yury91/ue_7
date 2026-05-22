import CoreImage
import AppKit

extension CIImage {

    // Scales the image so its longest dimension equals `maxDimension`.
    func scaledForPreview(maxDimension: CGFloat) -> CIImage {
        let longest = max(extent.width, extent.height)
        guard longest > maxDimension else { return self }
        let scale = maxDimension / longest
        return transformed(by: .init(scaleX: scale, y: scale))
    }
}

extension CGImage {
    var nsImage: NSImage {
        NSImage(cgImage: self, size: NSSize(width: width, height: height))
    }
}
