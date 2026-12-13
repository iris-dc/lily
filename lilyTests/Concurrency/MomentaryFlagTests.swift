import Testing
@testable import lily

/// A flag that stands for a moment: up at the raise, down once its time has passed, and held up by the latest
/// raise, whatever an earlier one's timer does.
@MainActor
struct MomentaryFlagTests {
    private let sleep = HeldSleep()

    private func makeFlag(lasting duration: Duration = .seconds(2)) -> MomentaryFlag {
        MomentaryFlag(lasting: duration, sleep: { [sleep] in try await sleep.sleep(for: $0) })
    }

    @Test func theFlagStandsUntilItsTimeHasPassed() async {
        let flag = makeFlag(lasting: .seconds(3))
        #expect(!flag.isRaised && sleep.requested.isEmpty)

        let raise = Task { await flag.raise() }
        await settle(until: { sleep.held.count == 1 })
        #expect(flag.isRaised && sleep.requested == [.seconds(3)])

        sleep.release()
        await raise.value
        #expect(!flag.isRaised)
    }

    /// A raise while the flag stands starts the moment again: the earlier raise's timer lowers nothing.
    @Test func anEarlierRaisesTimerDoesNotLowerTheFlagALaterOneHoldsUp() async {
        let flag = makeFlag()
        let early = Task { await flag.raise() }
        await settle(until: { sleep.held.count == 1 })
        let late = Task { await flag.raise() }
        await settle(until: { sleep.held.count == 2 })

        early.cancel()
        await early.value
        #expect(flag.isRaised && sleep.held.count == 1, "the later raise's moment is still running")

        sleep.release()
        await late.value
        #expect(!flag.isRaised)
    }

    /// Down again, the flag takes its next raise like its first.
    @Test func theFlagIsRaisedAgainAfterItCameDown() async {
        let flag = makeFlag()
        let first = Task { await flag.raise() }
        await settle(until: { sleep.held.count == 1 })
        sleep.release()
        await first.value

        let second = Task { await flag.raise() }
        await settle(until: { sleep.held.count == 1 })
        #expect(flag.isRaised && sleep.requested.count == 2)

        sleep.release()
        await second.value
        #expect(!flag.isRaised)
    }

    /// Nobody waits for a caller that was cancelled: its moment is over at once.
    @Test func aCancelledRaiseLowersTheFlagAtOnce() async {
        let flag = makeFlag()
        let raise = Task { await flag.raise() }
        await settle(until: { sleep.held.count == 1 })

        raise.cancel()
        await raise.value

        #expect(!flag.isRaised && sleep.held.isEmpty)
    }
}
