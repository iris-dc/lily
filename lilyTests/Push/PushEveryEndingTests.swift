import Foundation
import Testing
@testable import lily

/// Every way the session controller ends a session reaches the device: the user's sign-out, a session the pool
/// gave up, a cached one the launch's check drops, and a deleted account.
@MainActor
struct PushEveryEndingTests {
    enum Ending: CaseIterable {
        case signOut, expiry, droppedAtLaunch, accountDeleted

        /// Whether the session can still speak for itself when it ends.
        var hasAToken: Bool { self == .signOut }
    }

    /// Keeps the push harness's caller in step with the session, as the app's identity provider reads it.
    @MainActor
    private final class CallerMirror: SessionObserver {
        private let identity: FakeIdentityProvider

        init(identity: FakeIdentityProvider) {
            self.identity = identity
        }

        func sessionDidEnd() { identity.currentUserID = nil }
    }

    private let push = PushHarness()
    private let session = SessionHarness()

    private var owed: [OwedDeviceRemoval] {
        guard let data = push.defaults.data(forKey: AppConfig.Push.owedRemovalsKey) else { return [] }
        return (try? JSONDecoder().decode([OwedDeviceRemoval].self, from: data)) ?? []
    }

    private func end(_ controller: SessionController, by ending: Ending) async {
        switch ending {
        case .signOut:
            await controller.signOut()
        case .expiry:
            await controller.endExpiredSession()
        case .droppedAtLaunch:
            session.auth.restoreResult = .success(nil)
            await controller.restore()
        case .accountDeleted:
            controller.beginAccountDeletion()
            await controller.endDeletedSession()
        }
    }

    @Test(arguments: Ending.allCases)
    func everyWayASessionEndsSilencesTheDeviceAndSettlesOrOwesItsRemoval(_ ending: Ending) async {
        session.store.stored = .signedIn(TestFixtures.session)
        let controller = session.makeController()
        let mirror = CallerMirror(identity: push.identity)
        let observers: [any SessionObserver] = [mirror, push.coordinator]
        observers.forEach(controller.addObserver)
        await push.coordinator.sync()
        #expect(push.registrar.delivers && push.coordinator.registered != nil)
        // As the API client answers a request no token is to be had for: refused, and never sent.
        if !ending.hasAToken { push.devices.unregisterError = .sessionExpired }

        await end(controller, by: ending)

        #expect(controller.state == .signedOut && push.coordinator.registered == nil)
        #expect(!push.registrar.delivers && push.registrar.stopCount == 1)
        #expect(push.registrar.removedDeliveredCount == 1)
        switch ending {
        case .signOut:
            #expect(push.devices.unregisteredTokens == [push.registrar.token] && owed.isEmpty)
        case .expiry, .droppedAtLaunch:
            #expect(push.devices.unregisteredTokens.isEmpty && owed.map(\.token) == [push.registrar.token])
        case .accountDeleted:
            #expect(push.devices.unregisteredTokens.isEmpty && owed.isEmpty)
        }
    }
}
