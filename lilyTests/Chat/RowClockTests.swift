import Foundation
import Testing
@testable import lily

struct RowClockTests {
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)
    private let curve = MessageArrivalCurve.standard

    private func after(_ seconds: TimeInterval) -> Date {
        Self.start.addingTimeInterval(seconds)
    }

    /// A row with nothing under way is at rest and has no time leaving.
    @Test func aRowWithNoClockRests() {
        let clock = RowClock(arrivedAt: nil, timeRetiresAt: nil, curve: curve)
        #expect(clock.restsAt == nil && !clock.isMoving(at: Self.start))
        #expect(clock.frame(at: Self.start) == .resting && clock.retiringTime(at: Self.start) == nil)
    }

    @Test func anArrivingRowMovesUntilItsSpringSettles() {
        let clock = RowClock(arrivedAt: Self.start, timeRetiresAt: nil, curve: curve)
        #expect(clock.restsAt == after(curve.settlingDuration))
        #expect(clock.isMoving(at: after(curve.duration)) && !clock.isMoving(at: after(curve.settlingDuration)))
        #expect(clock.frame(at: after(curve.duration / 2)).reveal < 1)
        #expect(clock.frame(at: after(curve.settlingDuration)) == .resting)
        #expect(clock.retiringTime(at: after(curve.duration / 2)) == nil, "its own time stays")
    }

    /// The time goes from all of it to none over the spring's duration, never back, and the clock stops there rather
    /// than at the end of the settling.
    @Test func aRetiringTimeLeavesOverTheSpringsDuration() throws {
        let clock = RowClock(arrivedAt: nil, timeRetiresAt: Self.start, curve: curve)
        #expect(clock.retiringTime(at: Self.start) == 1)
        let early = try #require(clock.retiringTime(at: after(curve.duration / 4)))
        let late = try #require(clock.retiringTime(at: after(curve.duration * 3 / 4)))
        #expect(early < 1 && late < early && late > 0)
        #expect(clock.retiringTime(at: after(curve.duration)) == nil)
        #expect(clock.restsAt == after(curve.duration) && curve.duration < curve.settlingDuration)
        #expect(clock.frame(at: after(curve.duration / 2)) == .resting, "the row itself does not move")
    }

    /// A second message sent while the first still grows in: the first row's clock runs on past its own arrival
    /// until the time it gives up is gone, and reads that time on the later clock.
    @Test func aRetirementThatOutlastsTheArrivalKeepsTheClockRunning() throws {
        let retires = after(curve.settlingDuration - curve.duration / 2)
        let clock = RowClock(arrivedAt: Self.start, timeRetiresAt: retires, curve: curve)
        #expect(clock.restsAt == retires.addingTimeInterval(curve.duration))

        let afterTheArrival = after(curve.settlingDuration + curve.duration / 4)
        #expect(clock.isMoving(at: afterTheArrival) && clock.frame(at: afterTheArrival) == .resting)
        let left = try #require(clock.retiringTime(at: afterTheArrival))
        #expect(left > 0 && left < 1)
        #expect(clock.retiringTime(at: after(curve.duration / 2)) == 1, "nothing leaves before the next row arrives")
    }

    /// An arrival that outlasts the retirement ends the clock; the time is gone before.
    @Test func anArrivalThatOutlastsTheRetirementEndsTheClock() {
        let clock = RowClock(arrivedAt: Self.start, timeRetiresAt: after(0.01), curve: curve)
        #expect(clock.restsAt == after(curve.settlingDuration))
        #expect(clock.retiringTime(at: after(0.01 + curve.duration)) == nil)
    }

    /// Under Reduce Motion nothing moves: the row is whole and the time is gone at once.
    @Test func aStillCurveNeverMoves() {
        let clock = RowClock(arrivedAt: Self.start, timeRetiresAt: Self.start, curve: .still)
        #expect(!clock.isMoving(at: Self.start) && clock.restsAt == Self.start)
        #expect(clock.frame(at: Self.start) == .resting && clock.retiringTime(at: Self.start) == nil)
    }
}
