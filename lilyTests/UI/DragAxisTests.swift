import CoreGraphics
import Testing
@testable import lily

/// Which way a drag set off, and that the gestures sharing a lock get one answer for the drag's whole life.
@MainActor
struct DragAxisTests {
    @Test func sidewaysOnlyWhereTheFingerWentFurtherSideways() {
        #expect(DragAxis.of(CGSize(width: 14, height: 3)) == .horizontal)
        #expect(DragAxis.of(CGSize(width: -14, height: 3)) == .horizontal)
        #expect(DragAxis.of(CGSize(width: 3, height: -14)) == .vertical)
        #expect(DragAxis.of(CGSize(width: 9, height: 9)) == .vertical, "a tie is the vertical gesture's")
    }

    @Test func theLockKeepsTheFirstAnswerHoweverTheFingerWanders() {
        let lock = DragAxisLock()
        #expect(lock.axis(for: CGSize(width: 13, height: 2)) == .horizontal)
        #expect(lock.axis(for: CGSize(width: 20, height: 90)) == .horizontal, "the finger wandered")
        #expect(lock.axis(for: CGSize(width: 0, height: 200)) == .horizontal, "and the drag's end is judged the same")
    }

    /// Two gestures on one drag may see different translations by the time each asks; the first to ask decides.
    @Test func whoeverAsksSecondGetsTheFirstAnswer() {
        let lock = DragAxisLock()
        #expect(lock.axis(for: CGSize(width: 9, height: 8.5)) == .horizontal)
        #expect(lock.axis(for: CGSize(width: 9.5, height: 10)) == .horizontal)
    }

    @Test func aForgottenLockJudgesTheNextDragAnewEvenFromTheSamePoint() {
        let lock = DragAxisLock()
        #expect(lock.axis(for: CGSize(width: 13, height: 2)) == .horizontal)

        lock.forget()

        #expect(lock.axis(for: CGSize(width: 1, height: 13)) == .vertical)
        #expect(lock.axis(for: CGSize(width: 80, height: 13)) == .vertical)
    }
}
