import CoreGraphics
import Foundation
import ImageIO

/// Photos for upload: `CGImageSource` decodes the picture no larger than the kept part needs (`workingSide`), the
/// part to keep is cut out, and the result and its small copy are written as JPEGs (so every photo leaves the
/// device as `image/jpeg`, whatever the camera shot). A whole picture, or a frame that keeps more than the
/// photo's side, never lands in memory at the camera's size; a tight frame that keeps less than that side does,
/// since nothing smaller holds its pixels. The work runs off the main actor and dies with the caller
/// (`DetachedWork`).
final class ImagePhotoPreparer: PhotoPreparing {
    private let directory: URL
    private let logger: any Logging

    init(directory: URL = FileManager.default.temporaryDirectory, logger: any Logging) {
        self.directory = directory
        self.logger = logger
    }

    func prepare(_ data: Data, crop: CGRect?, spec: PhotoSpec) async throws -> PreparedPhoto {
        let directory = self.directory
        let photo = try await DetachedWork.run {
            try PhotoEncoding.prepare(data, crop: crop, spec: spec, in: directory)
        }
        logger.debug(.cache, "Photo prepared: \(photo.sizeBytes) B, \(photo.width)x\(photo.height)")
        return photo
    }
}

/// The CPU work of `ImagePhotoPreparer`, free of any actor so it runs on a detached task.
nonisolated enum PhotoEncoding {
    static func prepare(_ data: Data, crop: CGRect?, spec: PhotoSpec, in directory: URL) throws -> PreparedPhoto {
        try Task.checkCancellation()
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let upright = ImageFile.uprightSize(of: source) else { throw AppError.photo(.notAPicture) }
        let kept = (crop ?? .unit).intersection(.unit)
        guard !kept.isEmpty else { throw AppError.photo(.notAPicture) }
        let side = workingSide(upright: upright, kept: kept, maxDimension: spec.maxDimension)
        guard let whole = ImageFile.downsampled(source, maxDimension: side),
              let image = cut(whole, to: kept) else { throw AppError.photo(.notAPicture) }
        guard let jpeg = ImageFile.jpegData(image, quality: spec.jpegQuality) else { throw AppError.photo(.notAPicture) }
        guard jpeg.count <= spec.maxBytes else { throw AppError.photo(.tooLarge) }
        try Task.checkCancellation()
        let thumbnail = try thumbnailData(of: jpeg, spec: spec)
        let files = try write(jpeg, thumbnail: thumbnail, in: directory)
        return PreparedPhoto(fileURL: files.photo,
                             thumbnailURL: files.thumbnail,
                             sizeBytes: jpeg.count,
                             thumbnailSizeBytes: thumbnail.count,
                             width: image.width,
                             height: image.height)
    }

    /// The longest side to decode the whole picture at so that the kept part comes out `maxDimension` on its
    /// longest side: never more than the file holds. `upright` is the picture's size as it is seen, which the
    /// crop is given in.
    static func workingSide(upright: (width: Int, height: Int), kept: CGRect, maxDimension: Int) -> Int {
        let longest = Double(max(upright.width, upright.height))
        let keptLongest = max(kept.width * Double(upright.width), kept.height * Double(upright.height))
        guard keptLongest > Double(maxDimension) else { return Int(longest) }
        return Int((longest * Double(maxDimension) / keptLongest).rounded(.up))
    }

    private static func cut(_ image: CGImage, to kept: CGRect) -> CGImage? {
        guard kept != .unit else { return image }
        let width = Double(image.width)
        let height = Double(image.height)
        var size = CGSize(width: (kept.width * width).rounded(), height: (kept.height * height).rounded())
        // A square frame stays one: its two sides are rounded a pixel apart at most.
        if abs(size.width - size.height) <= 1 {
            let side = min(size.width, size.height)
            size = CGSize(width: side, height: side)
        }
        let rect = CGRect(origin: CGPoint(x: (kept.minX * width).rounded(), y: (kept.minY * height).rounded()), size: size)
        return image.cropping(to: rect.intersection(CGRect(x: 0, y: 0, width: width, height: height)))
    }

    /// The small copy, from the photo's own bytes through the one ImageIO recipe; over its cap it is encoded again
    /// at the fallback quality, and still over it the photo is refused: a photo is never stored without one.
    private static func thumbnailData(of jpeg: Data, spec: PhotoSpec) throws -> Data {
        guard let source = CGImageSourceCreateWithData(jpeg as CFData, nil),
              let small = ImageFile.downsampled(source, maxDimension: spec.thumbnailMaxDimension) else {
            throw AppError.photo(.notAPicture)
        }
        for quality in [spec.jpegQuality, spec.thumbnailFallbackQuality] {
            if let data = ImageFile.jpegData(small, quality: quality), data.count <= spec.thumbnailMaxBytes { return data }
        }
        throw AppError.photo(.tooLarge)
    }

    /// The photo and its small copy under one fresh name; a small copy that cannot be written takes the photo's
    /// file with it, so nothing is left that no one holds.
    private static func write(_ jpeg: Data, thumbnail: Data, in directory: URL) throws -> (photo: URL, thumbnail: URL) {
        let name = UUID().uuidString
        let photo = directory.appending(path: "\(name).\(AppConfig.Media.fileExtension)")
        let small = directory.appending(path: "\(name)\(AppConfig.Media.thumbnailFileSuffix).\(AppConfig.Media.fileExtension)")
        try jpeg.write(to: photo, options: .atomic)
        do {
            try thumbnail.write(to: small, options: .atomic)
        } catch {
            try? FileManager.default.removeItemIfPresent(at: photo)
            throw error
        }
        return (photo, small)
    }
}

nonisolated extension CGRect {
    /// The whole of a picture, in the unit square a crop is given in.
    static let unit = CGRect(x: 0, y: 0, width: 1, height: 1)
}
