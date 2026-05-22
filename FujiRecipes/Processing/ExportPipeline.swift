import CoreImage
import CoreGraphics
import ImageIO
import Foundation
import UniformTypeIdentifiers

struct ExportJob: Identifiable, Sendable {
    let id: UUID
    let sourceURL: URL
    let outputURL: URL
    let recipe: Recipe
    let settings: ExportSettings
}

enum ExportResult: Sendable {
    case success(URL)
    case failure(URL, Error)
}

// Batch-exports images by applying recipes and writing JPEG files.
// Uses a TaskGroup limited to half the active CPU cores to avoid thrashing.
final class ExportPipeline: Sendable {

    static let shared = ExportPipeline()
    private init() {}

    typealias ProgressHandler = @Sendable (Int, Int) -> Void  // (completed, total)

    func export(
        jobs: [ExportJob],
        onProgress: @escaping ProgressHandler
    ) async -> [ExportResult] {
        let total = jobs.count
        let concurrency = max(1, ProcessInfo.processInfo.activeProcessorCount / 2)
        var results: [ExportResult] = []
        var completed = 0

        await withTaskGroup(of: ExportResult.self) { group in
            var inFlight = 0
            var jobIndex = 0

            while jobIndex < jobs.count || inFlight > 0 {
                while inFlight < concurrency && jobIndex < jobs.count {
                    let job = jobs[jobIndex]
                    jobIndex += 1
                    inFlight += 1
                    group.addTask { await self.exportSingle(job) }
                }
                if let result = await group.next() {
                    inFlight -= 1
                    completed += 1
                    results.append(result)
                    onProgress(completed, total)
                }
            }
        }
        return results
    }

    // MARK: - Single Export

    private func exportSingle(_ job: ExportJob) async -> ExportResult {
        do {
            let rawImage  = try await RAWProcessor.shared.decodeRAW(for: job.sourceURL)
            let processed = await RecipeEngine.shared.apply(recipe: job.recipe, to: rawImage)
            try await writeJPEG(image: processed,
                                to: job.outputURL,
                                quality: job.settings.jpegQuality,
                                colorSpaceName: job.settings.colorSpace.cgColorSpaceName,
                                sourceURL: job.settings.preserveMetadata ? job.sourceURL : nil)
            return .success(job.outputURL)
        } catch {
            return .failure(job.sourceURL, error)
        }
    }

    // MARK: - JPEG Writer

    private func writeJPEG(image: CIImage,
                           to outputURL: URL,
                           quality: Double,
                           colorSpaceName: CFString,
                           sourceURL: URL?) async throws {
        let colorSpace = CGColorSpace(name: colorSpaceName) ?? CGColorSpaceCreateDeviceRGB()

        let ciContext = CIContext(options: [
            .workingColorSpace: colorSpace,
            .outputColorSpace:  colorSpace,
            .useSoftwareRenderer: false
        ])

        guard let cgImage = ciContext.createCGImage(image, from: image.extent,
                                                    format: .RGBA8,
                                                    colorSpace: colorSpace)
        else { throw ProcessorError.renderFailed }

        // Ensure output directory exists
        try FileManager.default.createDirectory(
            at: outputURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        guard let destination = CGImageDestinationCreateWithURL(
            outputURL as CFURL, UTType.jpeg.identifier as CFString, 1, nil
        ) else {
            throw ProcessorError.exportFailed("Could not create destination at \(outputURL.path)")
        }

        var imageProps: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: quality
        ]

        // Copy EXIF / IPTC from source if requested
        if let src = sourceURL,
           let source = CGImageSourceCreateWithURL(src as CFURL, nil),
           let meta = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] {
            for (key, value) in meta {
                imageProps[key] = value
            }
            // Always re-set quality (metadata copy might carry original quality)
            imageProps[kCGImageDestinationLossyCompressionQuality] = quality
        }

        CGImageDestinationAddImage(destination, cgImage, imageProps as CFDictionary)
        guard CGImageDestinationFinalize(destination) else {
            throw ProcessorError.exportFailed("CGImageDestinationFinalize failed")
        }
    }
}

// Convenience extension so ExportPipeline can call RAWProcessor without the actor wrapper noise
private extension RAWProcessor {
    func decodeRAW(for url: URL) async throws -> CIImage {
        try await decodeRAW(url: url)
    }
}
