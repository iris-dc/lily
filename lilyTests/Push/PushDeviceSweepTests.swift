import Foundation
import Testing
@testable import lily

/// After the account's sessions were ended everywhere, its next push round here takes the devices registered
/// before then off the account before it registers this one again: the phones that were signed out are sent
/// nothing more, and a device the account signed in on since keeps its row.
@MainActor
struct PushDeviceSweepTests {
    private let harness = PushHarness()
    private let userID = TestFixtures.user.id

    private var owed: [OwedDeviceRemoval] {
        guard let data = harness.defaults.data(forKey: AppConfig.Push.owedRemovalsKey) else { return [] }
        return (try? JSONDecoder().decode([OwedDeviceRemoval].self, from: data)) ?? []
    }

    @Test func anOwedSweepGoesOutBeforeTheRegistrationAndIsSettled() async {
        harness.sweeps.owing = [userID]

        await harness.coordinator.sync()

        #expect(harness.devices.calls == ["sweep", "register"])
        #expect(harness.sweeps.settled == [userID] && harness.sweeps.owing.isEmpty)
        #expect(harness.coordinator.registered?.userID == userID)
        #expect(harness.logs(.info).mentioning("Every device taken off the account").count == 1)
    }

    /// A sweep may be paid days after the sessions ended: it names the time they ended, never the time it is
    /// sent, so the devices the account signed in on in between are not removed; the debt settled is that one.
    @Test func theSweepNamesTheTimeTheSessionsEndedHoweverLateItIsPaid() async {
        let ended = PushHarness.now.addingTimeInterval(-3 * .day)
        harness.sweeps.endedAt = ended
        harness.sweeps.owing = [userID]

        await harness.coordinator.sync()

        #expect(harness.devices.sweptBefore == [ended] && harness.sweeps.settledMoments == [ended])
    }

    @Test func aRoundThatOwesNoSweepSendsNone() async {
        await harness.coordinator.sync()

        #expect(harness.devices.calls == ["register"] && harness.sweeps.settled.isEmpty)
    }

    /// The sweep removed this phone's row too, so a registration that would count as current is made again.
    @Test func aCurrentRegistrationIsMadeAgainAfterTheSweep() async {
        await harness.coordinator.sync()
        await harness.coordinator.sync()
        #expect(harness.devices.registrations.count == 1, "still current: nothing is sent")

        harness.sweeps.owing = [userID]
        await harness.coordinator.sync()

        #expect(harness.devices.calls == ["register", "sweep", "register"])
    }

    @Test func aSweepGoesOutWhereNotificationsAreNotAllowedToo() async {
        harness.registrar.status = .denied
        harness.sweeps.owing = [userID]

        await harness.coordinator.sync()

        #expect(harness.devices.calls == ["sweep"] && harness.sweeps.settled == [userID])
    }

    @Test func aSweepThatDoesNotLandStaysOwedAndTheRegistrationStillGoesOut() async {
        harness.sweeps.owing = [userID]
        harness.devices.sweepError = .network

        await harness.coordinator.sync()

        #expect(harness.devices.calls == ["register"])
        #expect(harness.sweeps.owing == [userID] && harness.sweeps.settled.isEmpty)
        #expect(harness.logs(.warning).mentioning("the sweep stays owed").count == 1)

        harness.devices.sweepError = nil
        await harness.coordinator.sync()

        #expect(harness.devices.calls == ["register", "sweep", "register"] && harness.sweeps.owing.isEmpty)
    }

    /// The rows the account owed a removal of before its sessions ended went with the sweep: no request names
    /// them afterwards.
    @Test func whatTheAccountOwedForSingleDevicesIsStruckByTheSweep() async {
        let other = String(repeating: "ef", count: 32)
        harness.clock.now = harness.sweeps.endedAt.addingTimeInterval(-.minute)
        harness.coordinator.noteOwed(token: other, by: userID)
        harness.coordinator.noteOwed(token: other, by: "u-2")
        harness.clock.now = PushHarness.now
        harness.sweeps.owing = [userID]

        await harness.coordinator.sync()

        #expect(harness.devices.unregisteredTokens.isEmpty)
        #expect(owed.count == 1 && owed.allSatisfy { $0.isOwed(by: "u-2") }, "another account's debt stands")
    }

    /// A removal the account came to owe after its sessions ended is of a device registered since, which the
    /// sweep leaves standing: it is paid by its own request in the same round.
    @Test func aRemovalOwedSinceTheSessionsEndedIsPaidByItsOwnRequest() async {
        let other = String(repeating: "ef", count: 32)
        harness.coordinator.noteOwed(token: other, by: userID)
        harness.sweeps.owing = [userID]

        await harness.coordinator.sync()

        #expect(harness.devices.calls == ["sweep", "register", "unregister"])
        #expect(harness.devices.unregisteredTokens == [other] && owed.isEmpty)
    }

    @Test func nobodySignedInSweepsNothing() async {
        harness.sweeps.owing = [userID]
        harness.identity.currentUserID = nil

        await harness.coordinator.sync()

        #expect(harness.devices.calls.isEmpty && harness.sweeps.owing == [userID])
    }

    @Test func anotherAccountsSweepIsNotThisSessionsToPay() async {
        harness.sweeps.owing = ["u-2"]

        await harness.coordinator.sync()

        #expect(harness.devices.calls == ["register"] && harness.sweeps.owing == ["u-2"])
    }
}
