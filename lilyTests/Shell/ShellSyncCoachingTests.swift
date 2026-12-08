import Foundation
import Testing
@testable import lily

/// The caller's bookings and own coach load with the other per-user loads of a run; the chain itself is
/// `ShellSyncTests`'.
@MainActor
struct ShellSyncCoachingTests {
    private let realtime: RealtimeHarness
    private let push = PushHarness()
    private let session = SessionHarness()
    private let bookings = SpyBookingsStore()
    private let coach = SpyCoachProfileStore()
    private let sync: ShellSync

    init() {
        let tokens = FakeAuthTokenProvider(token: JWTFixtures.token(expiringAt: Date(timeIntervalSince1970: 1_800_003_600)))
        let realtime = RealtimeHarness(tokens: tokens)
        self.realtime = realtime
        sync = ShellSync.make(session: session.controller,
                              realtime: realtime,
                              push: push,
                              coaching: ShellSync.Coaching(bookings: bookings, coach: coach))
    }

    /// After the session check, like everything a run loads for the caller.
    @Test func anActiveRunLoadsTheCallersBookingsAndOwnCoach() async {
        session.auth.restoreResult = .success(TestFixtures.session)
        session.auth.holdsRequests = true
        let sync = sync
        let run = Task { await sync.run(active: true, user: TestFixtures.user) }
        await settle(until: { session.auth.restoreCount == 1 })
        #expect(bookings.loadIfStaleCount == 0 && coach.loadIfStaleCount == 0)

        session.auth.releaseRequests()
        await run.value

        #expect(bookings.loadIfStaleCount == 1 && coach.loadIfStaleCount == 1)
    }

    @Test func aBackgroundRunLoadsNeither() async {
        await sync.run(active: false, user: TestFixtures.user)

        #expect(bookings.loadIfStaleCount == 0 && coach.loadIfStaleCount == 0)
    }
}
