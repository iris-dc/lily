import AVFoundation
import Foundation
import Testing
@testable import lily

/// The preparer over the two-second, 320x180 `tiny.mp4` fixture.
@MainActor
struct VideoPreparerTests {
    private let logger = SpyLogger()
    private let directory = FileManager.default.temporaryDirectory.appending(path: "prepared-\(UUID().uuidString)")

    init() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    private func makePreparer(limits: VideoPreparer.Limits = VideoPreparer.Limits()) -> VideoPreparer {
        VideoPreparer(limits: limits, directory: directory, logger: logger)
    }

    private func preparedLine(for id: String) -> String? {
        logger.messages(in: .chat, at: .debug).first { $0.hasPrefix("Attachment \(id) prepared:") }
    }

    @Test func aClipIsExportedWithAThumbnailAndItsHints() async throws {
        let draft = try await makePreparer().prepareVideo(at: TestFixtureFiles.tinyVideo, id: "v1", caps: .group)

        #expect(draft.id == "v1" && draft.kind == .video && draft.contentType == "video/mp4" && draft.state == .preparing)
        #expect(draft.fileURL.lastPathComponent == "v1.mp4" && draft.fileURL.path().hasPrefix(directory.path()))
        let written = try Data(contentsOf: draft.fileURL)
        #expect(draft.sizeBytes == written.count && draft.sizeBytes > 0)
        #expect(draft.sizeBytes <= AppConfig.Chat.Attachments.videoMaxBytes)
        #expect(draft.durationSeconds == 2 && draft.width == 320 && draft.height == 180 && draft.fileName == nil)
        let exported = AVURLAsset(url: draft.fileURL)
        let tracks = try await exported.loadTracks(withMediaType: .video)
        #expect(tracks.count == 1, "the export is a playable MP4")
        let thumbnail = try #require(draft.thumbnailURL)
        let size = try ImageFiles.dimensions(of: thumbnail)
        #expect(size.width == 320 && size.height == 180, "the frame keeps its size under the 512 px cap")
        #expect(draft.thumbnailSizeBytes == (try Data(contentsOf: thumbnail)).count)
        #expect(draft.uploadRequest.kind == .video && draft.uploadRequest.durationSeconds == 2)
        #expect(draft.uploadRequest.thumbnail != nil)
        #expect(draft.ref(attachmentID: "x").hasThumbnail)
        #expect(logger.messages(in: .chat, at: .debug).contains("Attachment v1 prepared: \(draft.sizeBytes) B, 2 s video"))
    }

    /// Every member of the room downloads the export: where and on what the clip was shot stays on the device.
    @Test func theExportLeavesWhereAndOnWhatTheClipWasShotBehind() async throws {
        let clip = try await VideoFiles.cameraClip(in: directory)
        let shot = try await VideoFiles.personalKeys(in: clip)
        #expect(shot == VideoFiles.personalKeys, "the clip handed over names the spot, the make, the model and the system")

        let draft = try await makePreparer().prepareVideo(at: clip, id: "v7", caps: .group)

        let sent = try await VideoFiles.personalKeys(in: draft.fileURL)
        #expect(sent.isEmpty)
        #expect(draft.durationSeconds == 2 && draft.width == 320 && draft.height == 180, "the clip itself is whole")
    }

    @Test func aClipLongerThanAllowedIsRefusedBeforeTheExport() async {
        var limits = VideoPreparer.Limits()
        limits.maxDurationSeconds = 1

        await #expect(throws: AppError.attachmentTooLarge(caps: .group)) {
            try await makePreparer(limits: limits).prepareVideo(at: TestFixtureFiles.tinyVideo, id: "v2", caps: .group)
        }
        #expect(!FileManager.default.fileExists(atPath: directory.appending(path: "v2.mp4").path()))
    }

    /// The cap is the room's, so a conversation's smaller one refuses what a group's would take.
    @Test func anExportOverTheRoomsByteCapIsDeletedAndRefused() async {
        let caps = AttachmentCaps(imageMaxBytes: 10, videoMaxBytes: 10, fileMaxBytes: 10)

        await #expect(throws: AppError.attachmentTooLarge(caps: caps)) {
            try await makePreparer().prepareVideo(at: TestFixtureFiles.tinyVideo, id: "v3", caps: caps)
        }
        #expect(!FileManager.default.fileExists(atPath: directory.appending(path: "v3.mp4").path()))
    }

    /// The byte cap and the duration are one rule: a clip that comes out over the room's cap at the first preset
    /// is made again at the next, where it used to be exported whole and then refused. Which of two presets
    /// weighs more for the fixture is measured, not assumed: its two seconds of 320x180 are below both frames,
    /// so neither is judged by an estimate.
    @Test func aClipOverTheCapAtOnePresetIsSentAtTheNext() async throws {
        let steps = [VideoExportStep(preset: AVAssetExportPreset1280x720, frame: CGSize(width: 1280, height: 720)),
                     VideoExportStep(preset: AVAssetExportPresetLowQuality)]
        var weights: [(step: VideoExportStep, bytes: Int)] = []
        for step in steps {
            var alone = VideoPreparer.Limits()
            alone.exportSteps = [step]
            let id = "w\(weights.count)"
            let draft = try await makePreparer(limits: alone).prepareVideo(at: TestFixtureFiles.tinyVideo, id: id, caps: .group)
            weights.append((step, draft.sizeBytes))
        }
        weights.sort { $0.bytes > $1.bytes }
        let (heavy, light) = (weights[0], weights[1])
        try #require(heavy.bytes > light.bytes + light.bytes / 5, "the two presets weigh \(heavy.bytes) and \(light.bytes)")
        let between = (heavy.bytes + light.bytes) / 2
        let caps = AttachmentCaps(imageMaxBytes: between, videoMaxBytes: between, fileMaxBytes: between)
        var ladder = VideoPreparer.Limits()
        ladder.exportSteps = [heavy.step, light.step]

        let draft = try await makePreparer(limits: ladder).prepareVideo(at: TestFixtureFiles.tinyVideo, id: "v10", caps: caps)

        #expect(draft.sizeBytes <= between && draft.sizeBytes < heavy.bytes)
        #expect(draft.sizeBytes == (try Data(contentsOf: draft.fileURL)).count, "one file is left, the one that is sent")
        #expect(draft.durationSeconds == 2, "the clip is whole")

        ladder.exportSteps = [heavy.step]
        await #expect(throws: AppError.attachmentTooLarge(caps: caps)) {
            try await makePreparer(limits: ladder).prepareVideo(at: TestFixtureFiles.tinyVideo, id: "v11", caps: caps)
        }
        #expect(!FileManager.default.fileExists(atPath: directory.appending(path: "v11.mp4").path()),
                "with no preset left it is refused")
    }

    /// Which presets are worth the work of an export: the ones the system estimates within the cap, and the ones
    /// it cannot judge, which the exported file settles.
    @Test func aPresetEstimatedOverTheCapIsPassedOverWithoutAnExport() {
        let presets = ["best", "middle", "least"]
        let cap = 50 * 1024 * 1024

        func worth(_ estimates: [Int64?]) -> [String] {
            VideoEncoding.presetsWorthExporting(presets, estimates: estimates, cap: cap)
        }

        #expect(worth([90_000_000, 60_000_000, 20_000_000]) == ["least"])
        #expect(worth([Int64(cap), 1, 1]) == presets, "at the cap fits")
        #expect(worth([nil, 90_000_000, 0]) == ["best", "least"], "no estimate, or none above zero, is no verdict")
        #expect(worth([90_000_000, 80_000_000, 70_000_000]).isEmpty)
    }

    /// An estimate is the preset's rate over the clip's length: it is believed only where the preset decides the
    /// picture, which a camera's recording is for every frame of the ladder and a small clip for none.
    @Test func anEstimateIsBelievedOnlyWhereThePresetScalesThePictureDown() {
        let hd = VideoExportStep(preset: "hd", frame: CGSize(width: 1280, height: 720))
        #expect(hd.scalesDown(CGSize(width: 1920, height: 1080)) && hd.scalesDown(CGSize(width: 1080, height: 1920)))
        #expect(hd.scalesDown(CGSize(width: 1280, height: 720)), "the same picture is the preset's own")
        #expect(!hd.scalesDown(CGSize(width: 848, height: 480)) && !hd.scalesDown(CGSize(width: 320, height: 180)))
        #expect(!hd.scalesDown(CGSize(width: 1280, height: 480)), "one side below the frame is a smaller picture")
        #expect(!VideoExportStep(preset: "quality").scalesDown(CGSize(width: 3840, height: 2160)), "a quality names no frame")
    }

    /// The ladder ends in a preset that names no frame, so it is always tried, and whose rate keeps the longest
    /// clip the composer takes under either room's cap.
    @Test func theLadderStartsAtTheSharpestPresetAndEndsAtOneThatIsAlwaysTried() {
        let ladder = AppConfig.Chat.Attachments.videoExportLadder
        #expect(ladder.map(\.preset) == [AVAssetExportPreset1280x720, AVAssetExportPreset960x540,
                                         AVAssetExportPreset640x480, AVAssetExportPresetMediumQuality])
        #expect(ladder.dropLast().allSatisfy { $0.frame != nil } && ladder.last?.frame == nil)
        #expect(VideoPreparer.Limits().exportSteps == ladder)
    }

    /// The wire takes a video without a thumbnail, so a thumbnail that cannot be written never refuses the clip.
    @Test func aFailedThumbnailStillSendsTheClip() async throws {
        let squatter = directory.appending(path: "v6.thumb.jpg")
        try FileManager.default.createDirectory(at: squatter, withIntermediateDirectories: true)

        let draft = try await makePreparer().prepareVideo(at: TestFixtureFiles.tinyVideo, id: "v6", caps: .group)

        #expect(draft.thumbnailURL == nil && draft.thumbnailSizeBytes == nil && draft.uploadRequest.thumbnail == nil)
        #expect(FileManager.default.fileExists(atPath: directory.appending(path: "v6.mp4").path()))
        #expect(draft.durationSeconds == 2)
        #expect(preparedLine(for: "v6")?.hasSuffix("no thumbnail") == true)
    }

    /// A cancelled prepare dies as a cancellation, never as a verdict, and leaves no file behind.
    @Test func removingAVideoMidPrepareCancelsTheExport() async {
        let preparer = makePreparer()
        let task = Task { try await preparer.prepareVideo(at: TestFixtureFiles.tinyVideo, id: "v9", caps: .group) }

        task.cancel()

        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(!FileManager.default.fileExists(atPath: directory.appending(path: "v9.mp4").path()))
    }

    /// The backend takes the duration as a positive integer: a clip under half a second is still one second, never zero.
    @Test func theDurationHintIsAPositiveWholeSecond() {
        #expect(VideoEncoding.wholeSeconds(0.3) == 1 && VideoEncoding.wholeSeconds(0) == 1)
        #expect(VideoEncoding.wholeSeconds(2.4) == 2 && VideoEncoding.wholeSeconds(2.6) == 3)
    }

    /// A degenerate track reports a zero size; the hint is left out rather than sent as a zero the backend refuses.
    @Test func aZeroDimensionIsNoHint() {
        #expect(VideoEncoding.positiveDimension(0) == nil && VideoEncoding.positiveDimension(0.4) == nil)
        #expect(VideoEncoding.positiveDimension(1279.6) == 1280)
    }

    @Test func aFileThatIsNoVideoIsRefused() async throws {
        let text = directory.appending(path: "notes.txt")
        try Data("not a video".utf8).write(to: text)

        await #expect(throws: AppError.attachmentTypeNotAllowed) {
            try await makePreparer().prepareVideo(at: text, id: "v4", caps: .group)
        }
    }
}
