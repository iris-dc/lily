import Foundation
import Testing
@testable import lily

/// The device once an account's session here has ended, however it ended: the system delivers nothing more and
/// shows nothing it delivered, and a removal the backend never heard of is owed until the account pays it or the
/// token is registered again.
@MainActor
struct PushSessionEndTests {
    private let harness = PushHarness()
    private let other = "u-2"

    private var token: String { harness.registrar.token }

    /// What the device holds as owed, as the next launch reads it.
    private var owed: [OwedDeviceRemoval] {
        guard let data = harness.defaults.data(forKey: AppConfig.Push.owedRemovalsKey) else { return [] }
        return (try? JSONDecoder().decode([OwedDeviceRemoval].self, from: data)) ?? []
    }

    /// The user registers the device, then the session ends where no request can be made for it: the removal
    /// is refused as `failure` and nobody is signed in afterwards.
    private func leaveOwing(_ failure: AppError = .sessionExpired) async {
        await harness.coordinator.sync()
        harness.devices.unregisterError = failure
        await harness.coordinator.sessionWillEnd()
        harness.identity.currentUserID = nil
        harness.coordinator.sessionDidEnd()
        harness.devices.unregisterError = nil
    }

    /// The app as its next launch builds it over what is on the device, with `userID` signed in.
    private func relaunched(as userID: String?) -> PushCoordinator {
        harness.identity.currentUserID = userID
        return harness.makeCoordinator()
    }

    @Test func aSignOutWhoseUnregisterFailedStillStopsDeliveryOnTheDevice() async {
        await harness.coordinator.sync()
        #expect(harness.registrar.delivers)
        harness.devices.unregisterError = .network

        await harness.coordinator.sessionWillEnd()
        harness.identity.currentUserID = nil
        harness.coordinator.sessionDidEnd()

        #expect(!harness.registrar.delivers && harness.registrar.stopCount == 1)
        #expect(harness.registrar.removedDeliveredCount == 1)
        #expect(owed.map(\.token) == [token] && harness.coordinator.registered == nil)
        #expect(harness.logs(.warning).mentioning("stays owed").count == 1)
        #expect(harness.logs(.info).mentioning("Device silenced").count == 1)
    }

    @Test func aSignOutThatUnregisteredOwesNothingAndSilencesTheDeviceToo() async {
        await harness.coordinator.sync()

        await harness.coordinator.sessionWillEnd()
        harness.identity.currentUserID = nil
        harness.coordinator.sessionDidEnd()

        #expect(harness.devices.unregisteredTokens == [token] && owed.isEmpty)
        #expect(!harness.registrar.delivers && harness.registrar.removedDeliveredCount == 1)
        #expect(harness.defaults.data(forKey: AppConfig.Push.owedRemovalsKey) == nil)
    }

    /// An answer lost on its way, or a process killed while it is out, must still owe the removal.
    @Test func theRemovalIsOwedBeforeItsRequestGoesOut() async {
        await harness.coordinator.sync()
        harness.devices.holdsRequests = true

        let signOut = Task { await harness.coordinator.sessionWillEnd() }
        await settle(until: { harness.devices.isHolding })
        #expect(owed.map(\.token) == [token])

        harness.devices.releaseRequests()
        await signOut.value
        #expect(owed.isEmpty)
    }

    /// The state a process killed between the note and the session's end leaves: the user is still signed in
    /// and the registration still stands, so the note is settled without taking the device off the account.
    @Test func aSignOutKilledMidwayKeepsTheDeviceRegistered() async throws {
        await harness.coordinator.sync()
        let note = OwedDeviceRemoval(token: token, userID: TestFixtures.user.id, since: PushHarness.now)
        harness.defaults.set(try JSONEncoder().encode([note]), forKey: AppConfig.Push.owedRemovalsKey)

        let next = relaunched(as: TestFixtures.user.id)
        await next.sync()

        #expect(harness.devices.unregisteredTokens.isEmpty && owed.isEmpty)
        #expect(next.registered?.token == token && harness.devices.registrations.count == 1)
    }

    /// No address, no user id: the account is named by a digest, the device by the token the request needs.
    @Test func theMarkNamesNoAccount() async throws {
        await leaveOwing()

        let data = try #require(harness.defaults.data(forKey: AppConfig.Push.owedRemovalsKey))
        let text = try #require(String(data: data, encoding: .utf8))
        let email = try #require(TestFixtures.user.email)
        #expect(!text.contains(TestFixtures.user.id) && !text.contains(email))
        #expect(owed.map(\.account) == [TestFixtures.user.id.sha256Hex] && owed.first?.since == PushHarness.now)
        #expect(harness.defaults.data(forKey: AppConfig.Push.lastRegistrationKey) == nil)
    }

    /// The account's own session is the only one that may take its device off it.
    @Test func anAccountThatReturnsPaysWhatItOwes() async {
        await leaveOwing()
        harness.registrar.status = .denied

        await relaunched(as: TestFixtures.user.id).sync()

        #expect(harness.devices.unregisteredTokens == [token] && owed.isEmpty)
        #expect(harness.logs(.info).mentioning("unregistered for push").count == 1)
    }

    @Test func aRemovalThatFailsAgainStaysOwed() async {
        await leaveOwing()
        harness.registrar.status = .denied
        harness.devices.unregisterError = .network

        await relaunched(as: TestFixtures.user.id).sync()

        #expect(owed.map(\.token) == [token])
        #expect(harness.logs(.warning).mentioning("stays owed").count == 2)
    }

    @Test func anotherAccountNeverPaysWithItsOwnSession() async {
        await leaveOwing()
        harness.registrar.status = .denied

        await relaunched(as: other).sync()

        #expect(harness.devices.unregisteredTokens.isEmpty && owed.map(\.token) == [token])
    }

    /// The backend moves a token to the account that registers it, so the registration is the payment.
    @Test func aRegistrationOfTheTokenSettlesWhatWasOwedForIt() async {
        await leaveOwing()

        await relaunched(as: other).sync()

        #expect(harness.devices.registrations.map(\.token) == [token, token] && owed.isEmpty)
        #expect(harness.devices.unregisteredTokens.isEmpty && harness.registrar.delivers)
    }

    /// The system handed out another token since: the old one is removed as the account, the new one registered.
    @Test func anAccountThatReturnsOnARotatedTokenRemovesTheOldOne() async {
        let first = token
        await leaveOwing()
        let rotated = String(repeating: "ef", count: 32)
        harness.registrar.token = rotated

        let next = relaunched(as: TestFixtures.user.id)
        await next.sync()

        #expect(harness.devices.unregisteredTokens == [first] && owed.isEmpty)
        #expect(next.registered?.token == rotated)
    }

    /// A removal goes out as whoever is signed in when it is sent: once the account has left again, nothing
    /// is sent for it, and what it owes waits for it.
    @Test func nothingIsPaidForAnAccountThatLeftWhileItsRegistrationWasOut() async {
        let first = token
        await leaveOwing()
        let rotated = String(repeating: "ef", count: 32)
        harness.registrar.token = rotated
        let next = relaunched(as: TestFixtures.user.id)
        let harness = harness, other = other
        harness.devices.onRegister = { harness.identity.currentUserID = other }

        await next.sync()

        #expect(harness.devices.unregisteredTokens.isEmpty && next.registered == nil)
        #expect(Set(owed.map(\.token)) == [first, rotated])
        #expect(owed.allSatisfy { $0.isOwed(by: TestFixtures.user.id) })
    }

    /// Asking the system for a token turns its delivery on; with the departed account's row still standing its
    /// notifications would reach whoever is signed in now.
    @Test func aRegistrationThatFailsWhileTheDeviceIsOwedStopsDeliveryAgain() async {
        await leaveOwing()
        let stops = harness.registrar.stopCount
        harness.devices.registerError = .network

        await relaunched(as: other).sync()

        #expect(!harness.registrar.delivers && harness.registrar.stopCount == stops + 1)
        #expect(owed.map(\.token) == [token] && harness.registrar.removedDeliveredCount == 1)
    }

    /// What the signed-in account itself owes for the token is its own row at the backend: its notifications
    /// are its to get, whether or not this registration landed.
    @Test func aRegistrationThatFailsForTheAccountThatOwesTheTokenLeavesDeliveryOn() async {
        await leaveOwing()
        harness.devices.registerError = .network

        await relaunched(as: TestFixtures.user.id).sync()

        #expect(harness.registrar.delivers && owed.map(\.token) == [token])
    }

    @Test func aRegistrationThatFailsWithNothingOwedLeavesDeliveryOn() async {
        harness.devices.registerError = .network

        await harness.coordinator.sync()

        #expect(harness.registrar.delivers && harness.registrar.stopCount == 0)
    }

    @Test func aRegistrationThatLandsForAnAccountThatLeftIsOwed() async {
        let harness = harness
        harness.devices.onRegister = { harness.identity.currentUserID = nil }

        await harness.coordinator.sync()

        #expect(harness.coordinator.registered == nil && owed.map(\.token) == [token])
        #expect(owed.first?.isOwed(by: TestFixtures.user.id) == true)
    }

    @Test func aRemovalOwedForLongerThanTheBackendKeepsADeviceIsDropped() async {
        await leaveOwing()
        harness.clock.now = PushHarness.now.addingTimeInterval(AppConfig.Push.deviceRowLifetime + 1)
        harness.registrar.status = .denied

        await relaunched(as: TestFixtures.user.id).sync()

        #expect(harness.devices.unregisteredTokens.isEmpty)
        #expect(harness.defaults.data(forKey: AppConfig.Push.owedRemovalsKey) == nil)
    }

    /// The deletion job removes the account's devices with it: nothing is asked, nothing stays owed.
    @Test func aDeletedAccountOwesNothingAnyMore() async {
        await leaveOwing()
        harness.registrar.status = .denied
        let next = relaunched(as: TestFixtures.user.id)

        await next.sessionWillEndWithoutNetwork()
        harness.identity.currentUserID = nil
        next.sessionDidEnd()

        #expect(harness.devices.unregisteredTokens.isEmpty && owed.isEmpty)
        #expect(!harness.registrar.delivers)
    }

    /// The sign-out is the account's last word here: what it owes from an earlier session goes with it.
    @Test func aSignOutPaysWhatTheAccountOwedFromBefore() async {
        await leaveOwing()
        harness.registrar.status = .denied
        harness.devices.unregisterError = .network
        let next = relaunched(as: TestFixtures.user.id)
        await next.sync()
        harness.devices.unregisterError = nil

        await next.sessionWillEnd()

        #expect(harness.devices.unregisteredTokens == [token] && owed.isEmpty)
    }

    /// An account that left before the app knew to say so may still be registered with the system.
    @Test func aLaunchWithNobodySignedInSilencesTheDeviceOnce() async {
        harness.identity.currentUserID = nil

        await harness.coordinator.sync()
        await harness.coordinator.sync()

        #expect(harness.registrar.stopCount == 1 && harness.registrar.removedDeliveredCount == 1)
        #expect(harness.devices.registrations.isEmpty && harness.registrar.tokenRequestCount == 0)
    }
}
