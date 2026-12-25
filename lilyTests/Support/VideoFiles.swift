import AVFoundation
import Foundation
import Testing

/// Facts a test reads off a video file, and the video files a test writes.
enum VideoFiles {
    /// What a camera writes into a clip about where and on what it was shot.
    static let personalKeys: Set<AVMetadataKey> = [.commonKeyLocation, .commonKeyMake, .commonKeyModel, .commonKeySoftware]

    /// The fixture clip rewritten as a camera writes one: a QuickTime file whose metadata names the spot, the make,
    /// the model and the system. The samples are copied as they are, so it is the fixture's two seconds of 320x180.
    static func cameraClip(in directory: URL) async throws -> URL {
        let url = directory.appending(path: "camera-\(UUID().uuidString).mov")
        let session = try #require(AVAssetExportSession(asset: AVURLAsset(url: TestFixtureFiles.tinyVideo),
                                                        presetName: AVAssetExportPresetPassthrough))
        session.metadata = [item(.quickTimeMetadataLocationISO6709, "+54.3520+018.6466+012.000/"),
                            item(.quickTimeMetadataMake, "Apple"),
                            item(.quickTimeMetadataModel, "iPhone 17 Pro"),
                            item(.quickTimeMetadataSoftware, "26.5")]
        try await session.export(to: url, as: .mov)
        return url
    }

    /// Which of `personalKeys` the file carries, in the file's own metadata or in a track's, whatever the format.
    static func personalKeys(in url: URL) async throws -> Set<AVMetadataKey> {
        let asset = AVURLAsset(url: url)
        var items = try await asset.load(.metadata)
        for track in try await asset.load(.tracks) {
            items += try await track.load(.metadata)
        }
        return personalKeys.intersection(items.compactMap(\.commonKey))
    }

    private static func item(_ identifier: AVMetadataIdentifier, _ value: String) -> AVMetadataItem {
        let item = AVMutableMetadataItem()
        item.identifier = identifier
        item.value = value as NSString
        item.dataType = kCMMetadataBaseDataType_UTF8 as String
        return item
    }
}
