import Foundation
import Testing
@testable import lily

/// A run ends by handing the backend the purchases the store holds for the caller; the chain itself is
/// `ShellSyncTests`'.
@MainActor
struct ShellSyncPremiumTests {
    private let realtime: RealtimeHarness
    private let push = PushHarness()
    private let session = SessionHarness()
    private let premium = SpyPremiumSettling()
    private let welcome = StubWelcomeOffering()
    private let sync: ShellSync

    init() {
        let tokens = FakeAuthTokenProvider(token: JWTFixtures.token(expiringAt: Date(timeIntervalSince1970: 1_800_003_600)))
        let realtime = RealtimeHarness(tokens: tokens)
        self.realtime = realtime
        sync = ShellSync.make(session: session.controller,
                              realtime: realtime,
                              push: push,
                              premium: ShellSync.Premium(store: premium, welcome: welcome))
    }

    @Test func anActiveRunSettlesPremiumOnce() async {
        session.auth.restoreResult = .success(TestFixtures.session)

        await sync.run(active: true, user: TestFixtures.user)

        #expect(premium.settleCount == 1)
    }

    @Test func aBackgroundRunSettlesNothing() async {
        await sync.run(active: false, user: TestFixtures.user)

        #expect(premium.settleCount == 0)
    }
}

/// The welcome offer covers the shell's entry as the interests page does: the notifications offer waits for it.
@MainActor
struct ShellSyncWelcomeTests {
    private let realtime: RealtimeHarness
    private let push = PushHarness()
    private let session = SessionHarness()
    private let welcome = StubWelcomeOffering()
    private let sync: ShellSync

    init() {
        let tokens = FakeAuthTokenProvider(token: JWTFixtures.token(expiringAt: Date(timeIntervalSince1970: 1_800_003_600)))
        let realtime = RealtimeHarness(tokens: tokens)
        self.realtime = realtime
        sync = ShellSync.make(session: session.controller,
                              realtime: realtime,
                              push: push,
                              premium: ShellSync.Premium(store: SpyPremiumSettling(), welcome: welcome))
        push.registrar.status = .notDetermined
        push.registrar.grants = true
    }

    @Test func thePermissionOfferWaitsForTheWelcomeOfferToClose() async {
        session.auth.restoreResult = .success(TestFixtures.session)
        welcome.isDue = true

        await sync.run(active: true, user: TestFixtures.user)
        #expect(push.registrar.requestCount == 0, "the notifications alert never lands on the offer")
        #expect(realtime.events.requestedScopes.isEmpty, "nor the position alert Explore's lists raise")

        #expect(welcome.dropCount == 1, "told once the caller's state was read: a member is owed no offer")

        welcome.isDue = false
        await sync.interestsDidSettle(active: true)
        #expect(push.registrar.requestCount == 1, "asked once it has closed")
        #expect(realtime.events.requestedScopes.contains(.upcoming), "and Explore loads")
    }
}
