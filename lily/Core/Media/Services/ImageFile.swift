import ImageIO
import UIKit
import UniformTypeIdentifiers

/// The one decode of a picture file for a view, at the side the view needs and never at the size the file declares.
/// The bytes reach the device from S3 as the sender put them there, so the header is read first (no pixel decoded) and
/// a picture declaring more pixels than `imageMaxDeclaredPixels` is refused unread: ImageIO downsamples a JPEG or a PNG
/// while reading, but builds a GIF's whole canvas before it can shrink it. What passes is decoded straight to
/// `maxDimension` on its longest side through `downsampled`, the one ImageIO recipe the upload side shares, never
/// upscaled, with the EXIF orientation applied in the pixels. The read and the decode run on a detached task, so neither
/// stalls the main actor.
nonisolated enum ImageFile {
    /// Why a file is not shown as a picture; `notAPicture` covers a missing file too.
    enum Refusal: Error, Equatable, Sendable {
        case notAPicture
        case overThePixelCap(width: Int, height: Int)
    }

    static func load(_ url: URL, maxDimension: Int) async throws -> UIImage {
        try await Task.detached(priority: .userInitiated) { try decoded(url, maxDimension: maxDimension) }.value
    }

    /// The decode of a picture the user picked themselves, still in memory (a photo before it is framed). The
    /// pixel cap is for files that reach the device from somebody else: the user's own 48 MP shot is theirs to use.
    static func load(_ data: Data, maxDimension: Int) async throws -> UIImage {
        try await Task.detached(priority: .userInitiated) {
            let options = [kCGImageSourceShouldCache: false] as CFDictionary
            guard let source = CGImageSourceCreateWithData(data as CFData, options) else { throw Refusal.notAPicture }
            return try decoded(source, maxDimension: maxDimension, capped: false)
        }.value
    }

    /// The pixel size the file's header declares, read without decoding.
    static func declaredSize(of source: CGImageSource) -> (width: Int, height: Int)? {
        guard let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int else { return nil }
        return (width, height)
    }

    /// The size the picture has once its EXIF orientation is applied: a portrait shot is stored on its side, so
    /// its declared sides change places. What a crop given in the upright picture's unit square is measured against.
    static func uprightSize(of source: CGImageSource) -> (width: Int, height: Int)? {
        guard let declared = declaredSize(of: source) else { return nil }
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let orientation = (properties?[kCGImagePropertyOrientation] as? UInt32).flatMap(CGImagePropertyOrientation.init)
        switch orientation {
        case .leftMirrored, .right, .rightMirrored, .left: return (declared.height, declared.width)
        default: return declared
        }
    }

    /// The source scaled so its longest side is at most `maxDimension`, never upscaled, with the EXIF orientation
    /// applied, so a portrait photo stays portrait; `nil` for bytes ImageIO cannot read as a picture.
    static func downsampled(_ source: CGImageSource, maxDimension: Int) -> CGImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxDimension,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    /// The image as JPEG bytes at `quality`; `nil` when ImageIO cannot write it.
    static func jpegData(_ image: CGImage, quality: Double) -> Data? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil) else {
            return nil
        }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        return CGImageDestinationFinalize(destination) ? data as Data : nil
    }

    /// Whether a header declaring `width` x `height` pixels is within `imageMaxDeclaredPixels`. A header may declare
    /// any 32-bit side, so a product that overflows `Int` is over the cap, never wrapped under it; no side may be empty.
    static func isWithinPixelCap(width: Int, height: Int) -> Bool {
        guard width > 0, height > 0 else { return false }
        let (pixels, overflow) = width.multipliedReportingOverflow(by: height)
        return !overflow && pixels <= AppConfig.Chat.Attachments.imageMaxDeclaredPixels
    }

    private static func decoded(_ url: URL, maxDimension: Int) throws -> UIImage {
        let options = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, options) else { throw Refusal.notAPicture }
        return try decoded(source, maxDimension: maxDimension, capped: true)
    }

    private static func decoded(_ source: CGImageSource, maxDimension: Int, capped: Bool) throws -> UIImage {
        guard let size = declaredSize(of: source) else { throw Refusal.notAPicture }
        guard !capped || isWithinPixelCap(width: size.width, height: size.height) else {
            throw Refusal.overThePixelCap(width: size.width, height: size.height)
        }
        guard let image = downsampled(source, maxDimension: maxDimension) else { throw Refusal.notAPicture }
        return UIImage(cgImage: image)
    }
}
