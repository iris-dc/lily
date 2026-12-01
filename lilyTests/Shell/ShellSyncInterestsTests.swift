import Foundation
import Testing
@testable import lily

/// The interests page in the shell's sync: a sign-in's check is waited for before anything else loads, and the two
/// permission alerts (the position Explore's lists ask for, the notifications offer) wait for the page to close; the
/// main suite is at its type-body limit.
@MainActor
struct ShellSyncInterestsTests {
    private let realtime: RealtimeHarness
    private let push = PushHarness()
    private let session = SessionHarness()
    private let profiles = FakeProfileRepository()
    private let interests: InterestsPrompt
    private let sync: ShellSync

    init() {
        let tokens = FakeAuthTokenProvider(token: JWTFixtures.token(expiringAt: Date(timeIntervalSince1970: 1_800_003_600)))
        let realtime = RealtimeHarness(tokens: tokens)
        self.realtime = realtime
        interests = InterestsPrompt.make(profiles: profiles, identity: realtime.identity, logger: realtime.logger)
        sync = ShellSync.make(session: session.controller, realtime: realtime, push: push, interests: interests)
        session.auth.restoreResult = .success(TestFixtures.session)
        push.registrar.status = .notDetermined
        push.registrar.grants = true
    }

    /// The user signed in on the landing, as the session controller tells the prompt.
    private func signInOnTheLanding() {
        interests.sessionDidSignIn(overShell: false)
    }

    @Test func anAccountNeverAskedSeesThePageBeforeEitherPermissionAlert() async {
        signInOnTheLanding()
        await sync.run(active: true, user: TestFixtures.user)

        #expect(interests.isDue && profiles.profileCallCount == 1)
        #expect(push.registrar.requestCount == 0, "the notifications alert never lands on the page")
        #expect(realtime.events.requestedScopes.isEmpty, "nor the position alert Explore's lists raise")
        #expect(realtime.moderation.blocksRequestCount == 1, "the rest of the run went on under the page")

        interests.settle()
        await sync.interestsDidSettle(active: true)
        #expect(push.registrar.requestCount == 1 && push.devices.registrations.count == 1)
        #expect(realtime.events.requestedScopes.contains(.upcoming), "Explore loads once the page is gone")

        await sync.interestsDidSettle(active: true)
        #expect(push.registrar.requestCount == 1, "nothing is held any more")
    }

    /// A page that goes while the app is in the background starts nothing there; the next active run does it all.
    @Test func aPageClosedInTheBackgroundLeavesItAllToTheNextRun() async {
        signInOnTheLanding()
        await sync.run(active: true, user: TestFixtures.user)
        interests.settle()

        await sync.interestsDidSettle(active: false)
        #expect(push.registrar.requestCount == 0 && realtime.events.requestedScopes.isEmpty)

        await sync.run(active: true, user: TestFixtures.user)
        #expect(push.registrar.requestCount == 1 && realtime.events.requestedScopes.contains(.upcoming))
    }

    /// A guest who signs in inside the shell is not interrupted: the run loads and asks as for any account, and the
    /// profile is read alongside for the next launch.
    @Test func aSignInInsideTheShellRunsAsUsual() async {
        interests.sessionDidSignIn(overShell: true)

        await sync.run(active: true, user: TestFixtures.user)
        await settle(until: { profiles.profileCallCount == 1 })

        #expect(!interests.coversShell && push.registrar.requestCount == 1)
        #expect(realtime.events.requestedScopes.contains(.upcoming))
    }

    /// A page closed before the run reaches its push step held nothing: the run makes the offer, once.
    @Test func aPageClosedBeforeThePushStepIsOfferedOnceByTheRun() async {
        signInOnTheLanding()
        realtime.moderation.holdsRequests = true
        let sync = sync
        let run = Task { await sync.run(active: true, user: TestFixtures.user) }
        await settle(until: { realtime.moderation.blocksRequestCount == 1 })
        #expect(interests.isDue)

        interests.settle()
        await sync.interestsDidSettle(active: true)
        #expect(push.registrar.requestCount == 0, "nothing was held, so the closing asks nothing")

        realtime.moderation.releaseRequests()
        await run.value
        #expect(push.registrar.requestCount == 1)
    }

    @Test func anAccountThatAnsweredLoadsAndIsAskedInTheRun() async {
        profiles.profileResult = .success(.fixture(interests: [.padel]))
        signInOnTheLanding()

        await sync.run(active: true, user: TestFixtures.user)

        #expect(!interests.isDue && push.registrar.requestCount == 1)
        #expect(realtime.events.requestedScopes.contains(.upcoming))
    }

    /// The check comes first: the account and the connection wait for it.
    @Test func theInterestsCheckComesBeforeTheAccount() async {
        profiles.holdsRequests = true
        signInOnTheLanding()
        let sync = sync
        let run = Task { await sync.run(active: true, user: TestFixtures.user) }
        await settle(until: { profiles.profileCallCount == 1 })
        #expect(realtime.meRepository.meCallCount == 0 && realtime.transport.connectCount == 0)

        profiles.releaseRequests()
        await run.value
        #expect(interests.isDue && realtime.meRepository.meCallCount == 1)
    }

    @Test func aRunCancelledDuringTheInterestsCheckLoadsNothing() async {
        profiles.holdsRequests = true
        signInOnTheLanding()
        let sync = sync
        let run = Task { await sync.run(active: true, user: TestFixtures.user) }
        await settle(until: { profiles.profileCallCount == 1 })

        run.cancel()
        profiles.releaseRequests()
        await run.value

        #expect(realtime.meRepository.meCallCount == 0 && realtime.events.requestedScopes.isEmpty)
    }

    /// A sign-out under the page takes it away without the offer it held.
    @Test func aSignOutUnderThePageRaisesNoAlert() async {
        signInOnTheLanding()
        await sync.run(active: true, user: TestFixtures.user)
        #expect(interests.isDue)

        interests.sessionDidEnd()
        realtime.identity.currentUserID = nil
        push.identity.currentUserID = nil
        await sync.interestsDidSettle(active: true)

        #expect(push.registrar.requestCount == 0)
    }

    @Test func aBackgroundRunAsksNothing() async {
        await sync.run(active: false, user: TestFixtures.user)

        #expect(!interests.isDue && profiles.profileCallCount == 0)
    }
}
