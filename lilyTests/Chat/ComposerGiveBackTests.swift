import Foundation
import Testing
@testable import lily

@MainActor
struct ComposerGiveBackTests {
    private static let sent = Date(timeIntervalSince1970: 1_800_000_000)
    private let lasting: TimeInterval = 0.5

    /// A composer seen at rest at 60 pt, now holding three lines.
    private func threeLines() -> ComposerGiveBack {
        let giveBack = ComposerGiveBack()
        giveBack.measured(60, isAtRest: true)
        giveBack.measured(100, isAtRest: false)
        return giveBack
    }

    /// The draft's lines come back a frame later: the fall that matches is the composer's, once.
    @Test func theFallThatMatchesTheSentDraftIsClaimedOnce() {
        let giveBack = threeLines()
        giveBack.draftSent(at: Self.sent)
        #expect(giveBack.claims(40.3, at: Self.sent.addingTimeInterval(0.016), lasting: lasting))
        #expect(!giveBack.claims(40, at: Self.sent.addingTimeInterval(0.032), lasting: lasting))
    }

    /// The keyboard leaving, a fall of another size, is never the composer's, and neither is one that comes after
    /// the sent row is in.
    @Test func anotherFallOrALateOneIsNotTheComposers() {
        let giveBack = threeLines()
        giveBack.draftSent(at: Self.sent)
        #expect(!giveBack.claims(301, at: Self.sent.addingTimeInterval(0.1), lasting: lasting))
        #expect(!giveBack.claims(40, at: Self.sent.addingTimeInterval(lasting), lasting: lasting))
    }

    /// A one-line draft gives nothing back, a composer never seen at rest has nothing to measure against, and
    /// nothing is expected before a send.
    @Test func nothingIsExpectedWithoutSomethingToGiveBack() {
        let oneLine = ComposerGiveBack()
        oneLine.measured(60, isAtRest: true)
        oneLine.draftSent(at: Self.sent)
        #expect(!oneLine.claims(0.5, at: Self.sent, lasting: lasting))

        let restored = ComposerGiveBack()
        restored.measured(100, isAtRest: false)
        restored.draftSent(at: Self.sent)
        #expect(!restored.claims(40, at: Self.sent, lasting: lasting))

        #expect(!threeLines().claims(40, at: Self.sent, lasting: lasting))
    }

    /// The height at rest is the last one seen with nothing in the composer, so a quote bar's height counts too.
    @Test func theRestIsTheLastEmptyHeight() {
        let giveBack = threeLines()
        giveBack.measured(150, isAtRest: false)
        giveBack.draftSent(at: Self.sent)
        #expect(giveBack.claims(90, at: Self.sent, lasting: lasting))
    }
}
