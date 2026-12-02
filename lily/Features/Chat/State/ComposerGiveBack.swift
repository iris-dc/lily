import Foundation

/// What the composer is about to hand back to the transcript: a sent draft's lines, its quote and its attachments
/// leave the composer a frame after the message's row arrives, and the transcript keeps that room under the rows while
/// the row grows in (`ComposerSlack`). The composer says how much to expect when the draft goes; the transcript claims
/// a fall of the bottom that matches it, so the keyboard's going, which the system animates itself, is never taken for
/// the composer's. Held by reference and never observed: nothing draws from it.
@MainActor
final class ComposerGiveBack {
    private var height: CGFloat = 0
    /// The composer's height with nothing in it; `nil` until it has been seen so.
    private var restingHeight: CGFloat?
    private var expected: (height: CGFloat, since: Date)?

    /// The composer's height as laid out; `isAtRest` when it holds no text, quote, attachment or caption.
    func measured(_ height: CGFloat, isAtRest: Bool) {
        self.height = height
        if isAtRest { restingHeight = height }
    }

    /// The draft is going: what it added to the composer comes back.
    func draftSent(at date: Date = .now) {
        guard let restingHeight, height > restingHeight else {
            expected = nil
            return
        }
        expected = (height - restingHeight, date)
    }

    /// Whether a fall of the bottom at `date` is the one the last send announced, no longer ago than `lasting`. A fall
    /// claimed is not expected again.
    func claims(_ fall: CGFloat, at date: Date = .now, lasting: TimeInterval) -> Bool {
        guard let expected, date.timeIntervalSince(expected.since) < lasting,
              abs(fall - expected.height) <= DesignTokens.Layout.composerGiveBackTolerance else { return false }
        self.expected = nil
        return true
    }
}
