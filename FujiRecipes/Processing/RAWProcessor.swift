import CoreImage
import CoreGraphics
import ImageIO
import Foundation

// Decodes RAF (and other RAW) files to CIImage, loads thumbnails and metadata.
// All methods are safe to call from any Task — the actor serialises access to
// the shared CIContext and cache.
actor RAWProcessor {

    static let shared = RAWProcessor()

    // Single shared Metal-backed CIContext — never recreate per frame
    private let context: CIContext = {
        CIContext(options: [
            .workingColorSpace: CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!,
            .outputColorSpace:  CGColorSpace(name: CGColorSpace.linearSRGB)!,
            .useSoftwareRenderer: false,
            .priorityRequestLow: false
        ])
    }()

    private let thumbnailCache = NSCache<NSURL, CGImage>()

    private init() {
        thumbnailCache.countLimit = 500
        thumbnailCache.totalCostLimit = 150 * 1024 * 1024  // ~150 MB
    }

    // MARK: - Public API

    func thumbnail(for url: URL, maxDimension: CGFloat = 280) async throws -> CGImage {
        let key = url as NSURL
        if let cached = thumbnailCache.object(forKey: key) { return cached }

        let image = try makeThumbnail(url: url, maxDimension: maxDimension)
        let cost = image.width * image.height * 4
        thumbnailCache.setObject(image, forKey: key, cost: cost)
        return image
    }

    func decodeRAW(url: URL) async throws -> CIImage {
        if let filter = CIRAWFilter(imageURL: url) {
            filter.extendedDynamicRangeAmount = 0.0
            filter.boostAmount = 1.0
            guard let output = filter.outputImage else {
                throw ProcessorError.decodeFailed(url.lastPathComponent)
            }
            return output
        }
        // Fallback: standard image source (JPEG previews, TIFFs, etc.)
        return try decodeViaImageSource(url: url)
    }

    func metadata(for url: URL) async throws -> ImageMetadata {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any]
        else { throw ProcessorError.metadataFailed(url.lastPathComponent) }

        let exif = props[kCGImagePropertyExifDictionary as String] as? [String: Any]
        let tiff = props[kCGImagePropertyTIFFDictionary as String] as? [String: Any]

        return ImageMetadata(
            cameraModel:  tiff?[kCGImagePropertyTIFFModel as String] as? String,
            lensModel:    exif?[kCGImagePropertyExifLensModel as String] as? String,
            focalLength:  exif?[kCGImagePropertyExifFocalLength as String] as? Double,
            aperture:     exif?[kCGImagePropertyExifFNumber as String] as? Double,
            shutterSpeed: exif?[kCGImagePropertyExifExposureTime as String] as? Double,
            iso:          (exif?[kCGImagePropertyExifISOSpeedRatings as String] as? [Int])?.first,
            dateTaken:    nil,
            pixelWidth:   props[kCGImagePropertyPixelWidth as String]  as? Int ?? 0,
            pixelHeight:  props[kCGImagePropertyPixelHeight as String] as? Int ?? 0
        )
    }

    func renderToCGImage(_ ciImage: CIImage) throws -> CGImage {
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else {
            throw ProcessorError.renderFailed
        }
        return cgImage
    }

    // MARK: - Private Helpers

    private func makeThumbnail(url: URL, maxDimension: CGFloat) throws -> CGImage {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: maxDimension,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: false
        ]
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let thumb = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else { throw ProcessorError.decodeFailed(url.lastPathComponent) }
        return thumb
    }

    private func decodeViaImageSource(url: URL) throws -> CIImage {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else { throw ProcessorError.decodeFailed(url.lastPathComponent) }
        return CIImage(cgImage: cgImage)
    }
}

// MARK: - Errors

enum ProcessorError: LocalizedError {
    case decodeFailed(String)
    case metadataFailed(String)
    case renderFailed
    case exportFailed(String)

    var errorDescription: String? {
        switch self {
        case .decodeFailed(let name):   return "Could not decode "\(name)""
        case .metadataFailed(let name): return "Could not read metadata for "\(name)""
        case .renderFailed:             return "Render to CGImage failed"
        case .exportFailed(let msg):    return "Export failed: \(msg)"
        }
    }
}
