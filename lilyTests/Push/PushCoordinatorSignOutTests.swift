import Foundation
import Testing
@testable import lily

/// `PushCoordinator` cases that `PushCoordinatorTests`, at SwiftLint's type-body limit, has no room for.
@MainActor
struct PushCoordinatorSignOutTests {
    private let harness = PushHarness()

    /// The PUT in flight would otherwise leave this device registered to an account that is gone.
    @Test func aSignOutWaitsForTheRegistrationInFlight() async {
        harness.devices.holdsRequests = true
        let sync = Task { await harness.coordinator.sync() }
        await settle(until: { harness.devices.registrations.count == 1 })

        let signOut = Task { await harness.coordinator.sessionWillEnd() }
        await settle(until: { harness.sleep.held == [AppConfig.Push.unregisterTimeout] })
        harness.devices.releaseRequests()
        await sync.value
        await signOut.value

        #expect(harness.devices.unregisteredTokens == [harness.registrar.token])
        #expect(harness.coordinator.registered == nil)
        #expect(harness.logs(.info).mentioning("unregistered for push").count == 1)
        #expect(harness.defaults.data(forKey: AppConfig.Push.lastRegistrationKey) == nil)
    }

    @Test func aSignOutDuringARotatingRegistrationRemovesBothTokens() async {
        let first = harness.registrar.token
        await harness.coordinator.sync()
        harness.clock.now = PushHarness.now.addingTimeInterval(AppConfig.Push.reregisterInterval + 1)
        let rotated = String(repeating: "ef", count: 32)
        harness.registrar.token = rotated
        harness.devices.holdsRequests = true
        let sync = Task { await harness.coordinator.sync() }
        await settle(until: { harness.devices.registrations.count == 2 })

        let signOut = Task { await harness.coordinator.sessionWillEnd() }
        await settle(until: { harness.sleep.held == [AppConfig.Push.unregisterTimeout] })
        harness.devices.releaseRequests()
        await sync.value
        await signOut.value

        #expect(Set(harness.devices.unregisteredTokens) == [first, rotated])
        #expect(harness.devices.unregisteredTokens.count == 2)
        #expect(harness.coordinator.registered == nil)
    }

    /// The second sync is started only once the first one's PUT is held, and is given the main actor before the
    /// hold lifts: started together, the second could arrive after the first had ended and ask for a token of its own.
    @Test func concurrentSyncsRegisterOnce() async {
        harness.devices.holdsRequests = true
        let coordinator = harness.coordinator

        let first = Task { await coordinator.sync() }
        await settle(until: { harness.devices.isHolding })
        let second = Task { await coordinator.sync() }
        await drain()
        harness.devices.releaseRequests()
        await first.value
        await second.value

        #expect(harness.devices.registrations.count == 1)
        #expect(harness.registrar.tokenRequestCount == 1)
        #expect(coordinator.registered?.token == harness.registrar.token)
    }

    /// The account-deleted end (the deletion contract): the job removed the device rows with the account, so the
    /// stored registration is dropped without a DELETE going out.
    @Test func theAccountDeletedEndDropsTheRegistrationWithoutANetworkDelete() async {
        await harness.coordinator.sync()
        #expect(harness.coordinator.registered != nil)

        await harness.coordinator.sessionWillEndWithoutNetwork()
        harness.coordinator.sessionDidEnd()

        #expect(harness.devices.unregisteredTokens.isEmpty)
        #expect(harness.coordinator.registered == nil)
        #expect(harness.defaults.data(forKey: AppConfig.Push.lastRegistrationKey) == nil)
    }

    /// A tap kept for a session that never came back is not opened for the next account.
    @Test func aTapKeptWhileSignedOutIsDroppedByALaterSignOut() async {
        harness.identity.currentUserID = nil
        harness.coordinator.handleTap(.event(id: "e1"))
        harness.identity.currentUserID = "B"

        harness.coordinator.sessionDidEnd()
        harness.identity.currentUserID = "C"
        await harness.coordinator.openPendingTap()

        #expect(harness.events.fetchedEventIDs.isEmpty)
        #expect(harness.coordinator.pendingTap == nil)
    }
}
