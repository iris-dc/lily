import Foundation
import Testing
@testable import lily

/// The deadline every sign-out waits on (the device's removal, the statistics flush, the profile sheet's
/// lowering): the first outcome wins, the loser is cancelled and never waited for.
@MainActor
struct DeadlineTests {
    private struct TimedOut: Error {}
    private struct Broken: Error {}

    private let sleep = HeldSleep()
    private let ran = Marks()

    /// Work that ends first is the answer; the timer is cancelled, not slept out.
    @Test func workThatFinishesFirstReturnsAndCancelsTheTimer() async throws {
        try await Deadline.within(.seconds(1), sleep: sleep.sleep(for:)) { [ran] in ran.mark("work") }

        #expect(ran.entries == ["work"])
        await settle(until: { sleep.requested.count == 1 && sleep.held.isEmpty })
        #expect(sleep.requested == [.seconds(1)] && sleep.held.isEmpty)
    }

    /// A stalled request that hears no cancellation must not hold its caller: the caller's own error is thrown
    /// when the time is up, and what the work answers later is dropped.
    @Test func aTimerThatWinsThrowsTheGivenErrorAndDoesNotWaitForWorkThatIgnoresCancellation() async {
        let hold = RequestHold()
        hold.isEnabled = true
        let run = Task { [sleep, ran] in
            try await Deadline.within(.seconds(1), sleep: sleep.sleep(for:), orThrow: TimedOut()) {
                await hold.wait()
                ran.mark("work")
            }
        }
        await settle(until: { sleep.held.count == 1 && hold.isHolding })

        sleep.release()

        await #expect(throws: TimedOut.self) { try await run.value }
        #expect(ran.entries.isEmpty && hold.isHolding, "the work is still out, and nobody waited for it")

        hold.release()
        await settle(until: { ran.entries == ["work"] })
        #expect(ran.entries == ["work"], "it runs to its end; its result has nobody to go to")
    }

    @Test func withoutAnErrorOfItsOwnTheDeadlineThrowsExpired() async {
        let hold = RequestHold()
        hold.isEnabled = true
        let run = Task { [sleep] in
            try await Deadline.within(.seconds(1), sleep: sleep.sleep(for:)) { await hold.wait() }
        }
        await settle(until: { sleep.held.count == 1 && hold.isHolding })

        sleep.release()

        await #expect(throws: Deadline.Expired.self) { try await run.value }
        hold.release()
    }

    /// The work's own failure is the caller's to hear, not the deadline's.
    @Test func theWorksErrorIsRethrown() async {
        await #expect(throws: Broken.self) {
            try await Deadline.within(.seconds(1), sleep: sleep.sleep(for:), orThrow: TimedOut()) { throw Broken() }
        }
    }

    /// The loser is cancelled: work that listens stops instead of running on behind its caller's back.
    @Test func workThatLosesIsCancelled() async {
        let work = HeldSleep()
        let run = Task { [sleep, ran] in
            try await Deadline.within(.seconds(1), sleep: sleep.sleep(for:), orThrow: TimedOut()) {
                do {
                    try await work.sleep(for: .seconds(60))
                } catch {
                    ran.mark("cancelled")
                    throw error
                }
            }
        }
        await settle(until: { sleep.held.count == 1 && work.held.count == 1 })

        sleep.release()

        await #expect(throws: TimedOut.self) { try await run.value }
        await settle(until: { ran.entries == ["cancelled"] })
        #expect(ran.entries == ["cancelled"])
    }
}

/// What ran, in order.
@MainActor
private final class Marks {
    private(set) var entries: [String] = []

    func mark(_ name: String) {
        entries.append(name)
    }
}
