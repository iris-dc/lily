import Foundation
import SwiftUI
import Testing
@testable import lily

/// A notification tapped as the app launches, while the session check is still out: the device remembers a user
/// the pool may no longer have, or not the one it restores. The tap is opened once the check has settled, for
/// whoever is signed in then, and once.
@MainActor
struct PushTapAtLaunchTests {
    /// Keeps the push harness's caller in step with the session, as the app's identity provider reads it.
    @MainActor
    private final class CallerMirror: SessionObserver {
        private let identity: FakeIdentityProvider
        private let session: SessionController

        init(identity: FakeIdentityProvider, session: SessionController) {
            self.identity = identity
            self.session = session
            identity.currentUserID = session.state.user?.id
        }

        func sessionDidEnd() { identity.currentUserID = nil }
        func sessionDidRestore() { identity.currentUserID = session.state.user?.id }
    }

    /// One launch: the session over what the device kept, and the shell's sync over it, wired as the root does.
    @MainActor
    private struct Launch {
        let controller: SessionController
        let sync: ShellSync
        let mirror: CallerMirror
    }

    private let realtime = RealtimeHarness()
    private let push = PushHarness()
    private let session = SessionHarness()

    /// The app as it starts with `cached` on the device and the pool's answer to the check held back.
    private func launch(cached: StoredSession?, pool: AuthSession?) -> Launch {
        session.store.stored = cached
        session.auth.restoreResult = .success(pool)
        session.auth.holdsRequests = true
        push.events.result = .success([.fixture(id: "e1")])
        let controller = session.makeController()
        let mirror = CallerMirror(identity: push.identity, session: controller)
        let observers: [any SessionObserver] = [mirror, push.navigation, push.coordinator]
        observers.forEach(controller.addObserver)
        return Launch(controller: controller,
                      sync: ShellSync.make(session: controller, realtime: realtime, push: push),
                      mirror: mirror)
    }

    /// The launch's own restore begins, the notification is tapped while the pool has not answered, and
    /// nothing is read for it meanwhile; then the pool answers.
    private func tapWhileTheCheckIsOut(_ launch: Launch) async {
        let sync = launch.sync
        let restore = Task { await sync.restore() }
        await settle(until: { session.auth.hold.isHolding })
        push.relay.notificationTapped(.event(id: "e1"))
        await drain()
        #expect(push.events.fetchedEventIDs.isEmpty && push.navigation.chatPath.isEmpty,
                "nothing is read or opened before the pool answered")
        session.auth.releaseRequests()
        await restore.value
        await drain()
    }

    /// The pool no longer has the cached user: the session ends, and the tap goes with it. Nothing was read for
    /// the departed session, so no answer can land after the shell was reset, for whoever comes in next.
    @Test func aTapAtLaunchOpensNothingForASessionTheCheckEnds() async {
        let launch = launch(cached: .signedIn(TestFixtures.session), pool: nil)
        // A read made for the cached user would still be out when the session ends.
        push.events.holdsRequests = true

        await tapWhileTheCheckIsOut(launch)
        push.events.releaseRequests()
        await drain()

        #expect(launch.controller.state == .signedOut && push.events.fetchedEventIDs.isEmpty)
        #expect(push.navigation.selectedTab == .explore && push.navigation.chatPath.isEmpty,
                "no screen of the departed user waits on a stack")
        #expect(push.coordinator.pendingTap == nil && push.errorCenter.current == nil)
    }

    /// The pool restores another session than the device remembered, and it starts on Home: the tap is opened
    /// after that, for the restored user, so its screen is what shows.
    @Test func aTapAtLaunchOpensAfterARestoredSessionTookItsStartTab() async {
        let remembered = AuthSession(user: AuthUser(id: "u-0", email: "earlier@example.com"))
        let launch = launch(cached: .signedIn(remembered), pool: TestFixtures.session)

        await tapWhileTheCheckIsOut(launch)
        await settle(until: { !push.navigation.chatPath.isEmpty })

        #expect(launch.controller.state == .signedIn(TestFixtures.user) && push.identity.currentUserID == TestFixtures.user.id)
        #expect(push.navigation.selectedTab == .chat && push.navigation.chatPath.count == 1)
        #expect(push.events.fetchedEventIDs == ["e1"] && push.coordinator.pendingTap == nil)
    }

    /// The usual launch, the cache was right: the tap is opened after the check, once, although the launch's
    /// restore and the tap both ask for it.
    @Test func aTapAtLaunchOpensOnceForAVerifiedSession() async {
        let launch = launch(cached: .signedIn(TestFixtures.session), pool: TestFixtures.session)

        await tapWhileTheCheckIsOut(launch)
        await settle(until: { !push.navigation.chatPath.isEmpty })
        await drain()

        #expect(push.events.fetchedEventIDs == ["e1"] && push.navigation.chatPath.count == 1)
        #expect(push.navigation.selectedTab == .chat && push.coordinator.pendingTap == nil)
        #expect(session.auth.restoreCount == 1 && launch.controller.state == .signedIn(TestFixtures.user))
    }

    /// With the check answered a tap waits for nothing more, and where nobody is signed in it is dropped.
    @Test func aTapAfterTheCheckOpensAtOnceAndIsDroppedWhereNobodyIsSignedIn() async {
        let launch = launch(cached: .signedIn(TestFixtures.session), pool: TestFixtures.session)
        session.auth.releaseRequests()
        await launch.sync.restore()

        push.relay.notificationTapped(.event(id: "e1"))
        await settle(until: { !push.navigation.chatPath.isEmpty })
        #expect(push.events.fetchedEventIDs == ["e1"] && session.auth.restoreCount == 1)

        await launch.controller.signOut()
        push.relay.notificationTapped(.event(id: "e1"))
        await drain()
        #expect(push.coordinator.pendingTap == nil && push.events.fetchedEventIDs == ["e1"])
    }
}
