import Foundation
import Testing
@testable import lily

/// The two booking pushes: Laurel's payloads routed by `recipientRole`, and the two kinds a device may mute.
@MainActor
struct BookingPushTests {
    private let harness = PushHarness()
    private let bookingID = "b00c1e00-0000-4000-8000-000000000001"

    private func userInfo(_ json: String) throws -> [AnyHashable: Any] {
        let object = try ContractSamples.jsonObject(from: json)
        return Dictionary(uniqueKeysWithValues: object.map { (AnyHashable($0.key), $0.value) })
    }

    /// `kind` is the mute name; the three data keys sit beside `aps`, and there is no `inboxItemId`.
    @Test func laurelsPayloadsRouteByTheRecipientsRole() throws {
        #expect(PushPayload.tap(from: try userInfo(ContractSamples.pushBookingRequested))
                == .booking(id: bookingID, role: .coach))
        #expect(PushPayload.tap(from: try userInfo(ContractSamples.pushBookingApproved))
                == .booking(id: bookingID, role: .booker))
        #expect(PushPayload.tap(from: try userInfo(ContractSamples.pushBookingCancelledToCoach))
                == .booking(id: bookingID, role: .coach))
        #expect(PushPayload.tap(from: try userInfo(ContractSamples.pushBookingReminder))
                == .booking(id: bookingID, role: .booker))
        #expect(PushPayload.tap(from: try userInfo(ContractSamples.pushBookingReminderToCoach))
                == .booking(id: bookingID, role: .coach))
        #expect(PushTap.booking(id: "b1", role: .coach).logName == "booking b1 as the coach")
    }

    @Test func aBookingPayloadMissingAnIdOrARoleOpensNothing() {
        let keys = AppConfig.Push.Payload.self
        #expect(PushPayload.tap(from: [keys.kind: keys.bookingUpdate, keys.bookingID: bookingID]) == nil)
        #expect(PushPayload.tap(from: [keys.kind: keys.bookingReminder, keys.recipientRole: "coach"]) == nil)
        #expect(PushPayload.tap(from: [keys.kind: keys.bookingUpdate, keys.bookingID: "", keys.recipientRole: "coach"]) == nil)
        let newer: [AnyHashable: Any] = [keys.kind: keys.bookingUpdate, keys.bookingID: "b1", keys.recipientRole: "operator"]
        #expect(PushPayload.tap(from: newer) == .booking(id: "b1", role: .unknown("operator")))
    }

    /// A tapped booking notification goes where the inbox's card goes: through the notice opener.
    @Test func aTappedBookingNotificationOpensItsPane() async {
        let notices = SpyBookingNoticeOpener()
        harness.coordinator.bookingNotices = notices

        harness.coordinator.handleTap(.booking(id: bookingID, role: .coach))
        await harness.coordinator.openPendingTap()

        #expect(notices.opened == [.init(role: .coach, bookingID: bookingID, source: "a notification")])
        #expect(harness.coordinator.pendingTap == nil && harness.events.fetchedEventIDs.isEmpty)
        #expect(harness.logs(.info).mentioning("tapped for booking \(bookingID) as the coach").count == 1)
    }

    /// Opened where the session check left nobody signed in, it is dropped like a reminder's: whoever signs in
    /// next is not shown another account's booking.
    @Test func aTapWithNobodySignedInIsDroppedAndNeverOpenedForTheNextAccount() async {
        let notices = SpyBookingNoticeOpener()
        harness.coordinator.bookingNotices = notices
        harness.identity.currentUserID = nil

        harness.coordinator.handleTap(.booking(id: bookingID, role: .booker))
        await harness.coordinator.openPendingTap()
        #expect(notices.opened.isEmpty && harness.coordinator.pendingTap == nil)

        harness.identity.currentUserID = TestFixtures.user.id
        await harness.coordinator.openPendingTap()
        #expect(notices.opened.isEmpty)
    }

    /// The device mutes the two by the names the backend sends as `kind`, stored and registered like the others.
    @Test func theTwoKindsAreMutedByTheirWireNames() async {
        #expect(NotificationKind.bookingUpdate.wireName == "booking_update")
        #expect(NotificationKind.bookingReminder.wireName == "booking_reminder")
        #expect(NotificationKind.offered == NotificationKind.allCases && NotificationKind.allCases.count == 5)
        #expect(NotificationKind.bookingUpdate.isAboutBookings && !NotificationKind.eventReminder.isAboutBookings)
        #expect(AppBranding.Notifications.title(for: .bookingUpdate) == "Coaching updates")
        #expect(AppBranding.Notifications.title(for: .bookingReminder) == "Session reminders")

        harness.preferences.set(.bookingUpdate, enabled: false)
        harness.preferences.set(.bookingReminder, enabled: false)
        #expect(harness.preferences.mutedWireNames == ["booking_reminder", "booking_update"])
        #expect(NotificationPreferences(defaults: harness.defaults).mutedKinds == [.bookingUpdate, .bookingReminder])

        await harness.coordinator.sync()
        #expect(harness.devices.registrations.last?.mutedKinds == ["booking_reminder", "booking_update"])

        harness.preferences.set(.bookingUpdate, enabled: true)
        #expect(harness.preferences.isEnabled(.bookingUpdate) && !harness.preferences.isEnabled(.bookingReminder))
    }
}
