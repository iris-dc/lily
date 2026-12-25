import SwiftUI
import Testing
@testable import lily

/// The ring over a file that is going up, read off a picture of it: the white arc starts at twelve o'clock, runs
/// clockwise and covers the share of the circle that the progress names, so a bubble whose files go up again shows
/// how far each one is. The bubble hands the ring the share the outbox holds for the file.
@MainActor
struct ProgressRingInkTests {
    private static let size = DesignTokens.Layout.downloadRingSize
    private static let steps = 72

    /// Which of `steps` points round the ring, clockwise from twelve o'clock, are drawn in the arc's white.
    private func arc(at progress: Double) throws -> [Bool] {
        let picture = try #require(Picture.drawing(ProgressRing(progress: progress, size: Self.size), scale: 3))
        // The stroke is centred on the frame's edge, so its inner half is what the picture holds.
        let radius = Self.size / 2 - DesignTokens.Layout.progressRingWidth / 4
        return (0..<Self.steps).map { step in
            let angle = (Double(step) + 0.5) / Double(Self.steps) * 2 * .pi
            let point = CGPoint(x: Self.size / 2 + radius * sin(angle), y: Self.size / 2 - radius * cos(angle))
            return picture.pixel(at: point)?.isWhite ?? false
        }
    }

    @Test(arguments: [0.0, 0.1, 0.25, 0.5, 0.75, 0.9, 1.0])
    func theArcCoversTheShareTheProgressNames(progress: Double) throws {
        let arc = try arc(at: progress)
        let drawn = arc.filter { $0 }.count
        let expected = progress * Double(Self.steps)

        // The round cap reaches a step or so past each end of the arc.
        #expect(abs(Double(drawn) - expected) <= 3, "\(drawn) of \(Self.steps) steps drawn at \(progress)")
        // One run from twelve o'clock: once the arc ends nothing is drawn further round, the cap behind twelve aside.
        let run = arc.dropLast(2).prefix { $0 }.count
        #expect(run >= drawn - 2, "the arc at \(progress) is one run clockwise from the top")
    }

    @Test func noProgressDrawsNoArcAndAllOfItTheWholeRing() throws {
        #expect(try arc(at: 0).allSatisfy { !$0 })
        #expect(try arc(at: 1).allSatisfy { $0 })
    }

    /// More bytes sent is never less arc.
    @Test func theArcOnlyGrowsWithTheProgress() throws {
        let drawn = try stride(from: 0.0, through: 1.0, by: 0.05).map { try arc(at: $0).filter { $0 }.count }
        #expect(drawn == drawn.sorted() && Set(drawn).count > 15)
    }

    /// What the ring is handed on a bubble: the share the outbox holds for that file while its bytes go up again,
    /// nothing before the first of them, and no ring once the upload is over.
    @Test func aBubblesRingIsHandedTheShareOfItsOwnFile() {
        var draft = MessageDraft()
        draft.attachments = [.fixture(id: "a"), .fixture(id: "b")]
        var bubble = PendingMessage(draft: draft, sentAt: .now)
        #expect(bubble.shownAttachments.map(\.uploadShare) == [nil, nil])

        bubble.beginUpload()
        bubble.noteUpload(of: "b", share: 0.4)
        #expect(bubble.shownAttachments.map(\.uploadShare) == [0, 0.4])

        bubble.fail(losing: .uploads)
        #expect(bubble.shownAttachments.map(\.uploadShare) == [nil, nil])
    }
}
