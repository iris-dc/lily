import Foundation
import Testing
@testable import lily

struct ComposerSlackTests {
    private static let arrival = Date(timeIntervalSince1970: 1_800_000_000)
    private let curve = MessageArrivalCurve.standard

    private func after(_ seconds: TimeInterval) -> Date {
        Self.arrival.addingTimeInterval(seconds)
    }

    /// The composer's lines come back a frame into the arrival: the room is whole then, shrinks as the row grows and
    /// is gone when the row has settled, never growing on the way.
    @Test func theRoomGoesAsTheRowComes() {
        let slack = ComposerSlack(height: 40, since: after(0.016), rowArrivedAt: Self.arrival, curve: curve)
        #expect(slack.height(at: after(0.016)) == 40)
        let heights = stride(from: 0.016, through: curve.settlingDuration, by: 0.016).map { slack.height(at: after($0)) }
        #expect(zip(heights, heights.dropFirst()).allSatisfy { $0 >= $1 })
        #expect(slack.height(at: after(curve.duration)) < 1, "the row is all but in at the spring's duration")
        #expect(slack.height(at: slack.endsAt) == 0 && slack.endsAt == after(curve.settlingDuration))
    }

    /// The rows never move down: what the row has grown by since the room opened is never less than what the room
    /// gave up, for a bubble no shorter than the lines it took from the composer.
    @Test func theRowOutgrowsTheRoomItFills() {
        let opened = 0.016
        let slack = ComposerSlack(height: 40, since: after(opened), rowArrivedAt: Self.arrival, curve: curve)
        let rowHeight = 64.0
        func content(_ elapsed: TimeInterval) -> Double {
            rowHeight * curve.frame(elapsed: elapsed).reveal + Double(slack.height(at: after(elapsed)))
        }
        let contents = stride(from: opened, through: curve.settlingDuration, by: 0.008).map(content)
        #expect(zip(contents, contents.dropFirst()).allSatisfy { $1 >= $0 - 0.001 })
    }

    /// A reading from before it opened is the whole room; one opened after the row was in holds nothing.
    @Test func theRoomIsBoundedByItsOwnHeight() {
        let slack = ComposerSlack(height: 40, since: after(0.05), rowArrivedAt: Self.arrival, curve: curve)
        #expect(slack.height(at: after(0.01)) == 40)
        let late = ComposerSlack(height: 40, since: after(curve.settlingDuration), rowArrivedAt: Self.arrival, curve: curve)
        #expect(late.height(at: after(curve.settlingDuration)) == 0)
    }

    /// A second message of several lines sent while the first still grows in: what is left of the first room goes
    /// on with the second's, on the second row's clock.
    @Test func aSecondSendsFallAddsToWhatIsLeftOnItsOwnRowsClock() {
        let slack = ComposerSlack(height: 40, since: after(0.016), rowArrivedAt: Self.arrival, curve: curve)
        let left = slack.height(at: after(0.116))
        let widened = slack.widened(by: 20, at: after(0.116), underRowArrivedAt: after(0.1))
        #expect(widened.height(at: after(0.116)) == left + 20 && widened.rowArrivedAt == after(0.1))
        #expect(widened.height(at: after(curve.settlingDuration)) > 0, "the first row's end is not the room's")
        #expect(widened.height(at: widened.endsAt) == 0)
        #expect(widened.endsAt == after(0.1).addingTimeInterval(curve.settlingDuration))
    }
}
