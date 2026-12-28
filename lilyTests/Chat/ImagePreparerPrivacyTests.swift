import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers
@testable import lily

/// What a chat picture carries besides its pixels when it leaves the device: a camera writes where, with what and
/// when a shot was taken into the file, and none of that is in the picture or in its thumbnail. The profile and
/// coach photos' twin is `PhotoPrivacyTests`.
@MainActor
struct ImagePreparerPrivacyTests {
    private let logger = SpyLogger()
    private let directory = FileManager.default.temporaryDirectory.appending(path: "chat-privacy-\(UUID().uuidString)")

    init() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    /// A shot as a camera stores it: on its side, with the place, the camera and the moment in its header.
    private func cameraShot() throws -> Data {
        let context = try #require(CGContext(data: nil,
                                             width: 1600,
                                             height: 1200,
                                             bitsPerComponent: 8,
                                             bytesPerRow: 0,
                                             space: CGColorSpaceCreateDeviceRGB(),
                                             bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        context.setFillColor(red: 0.4, green: 0.5, blue: 0.6, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: 1600, height: 1200))
        let properties: [CFString: Any] = [
            kCGImagePropertyOrientation: 6,
            kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 54.352, kCGImagePropertyGPSLatitudeRef: "N",
                                            kCGImagePropertyGPSLongitude: 18.646, kCGImagePropertyGPSLongitudeRef: "E"],
            kCGImagePropertyTIFFDictionary: [kCGImagePropertyTIFFMake: "TestCam", kCGImagePropertyTIFFModel: "Model 48"],
            kCGImagePropertyExifDictionary: [kCGImagePropertyExifDateTimeOriginal: "2026:12:22 10:00:00",
                                             kCGImagePropertyExifLensModel: "Test lens"],
        ]
        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, try #require(context.makeImage()), properties as CFDictionary)
        try #require(CGImageDestinationFinalize(destination))
        return data as Data
    }

    private func header(of data: Data) throws -> [CFString: Any] {
        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        return try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
    }

    @Test func theShotItselfCarriesWhatACameraWrites() throws {
        let header = try header(of: try cameraShot())

        #expect(header[kCGImagePropertyGPSDictionary] != nil, "the test's picture must carry a place to lose")
        #expect((header[kCGImagePropertyTIFFDictionary] as? [CFString: Any])?[kCGImagePropertyTIFFModel] as? String == "Model 48")
    }

    @Test func aPreparedChatPictureCarriesNoPlaceCameraOrMoment() async throws {
        let preparer = ImagePreparer(limits: ImagePreparer.Limits(), directory: directory, logger: logger)

        let draft = try await preparer.prepareImage(try cameraShot(), id: "shot", caps: .group)

        for file in [draft.fileURL, try #require(draft.thumbnailURL)] {
            let header = try header(of: try Data(contentsOf: file))
            #expect(header[kCGImagePropertyGPSDictionary] == nil, "no place")
            let tiff = header[kCGImagePropertyTIFFDictionary] as? [CFString: Any] ?? [:]
            #expect(tiff[kCGImagePropertyTIFFMake] == nil && tiff[kCGImagePropertyTIFFModel] == nil, "no camera")
            let exif = header[kCGImagePropertyExifDictionary] as? [CFString: Any] ?? [:]
            #expect(exif[kCGImagePropertyExifDateTimeOriginal] == nil, "no moment")
            #expect(exif[kCGImagePropertyExifLensModel] == nil, "no lens")
            #expect(header[kCGImagePropertyOrientation] as? Int ?? 1 == 1, "the turn is in the pixels, not in a tag")
        }
    }
}
