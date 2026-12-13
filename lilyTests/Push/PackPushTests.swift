import Foundation
import Testing
@testable import lily

/// The pushes about a pack of sessions: Laurel sends them under the bookings' kind with the pack's id where a
/// booking's push has the booking's, so the payload is read as a pack's tap and opens the pane the pack stands on.
@MainActor
struct PackPushTests {
    private let harness = PushHarness()
    private let packID = ContractSamples.packID

    private func userInfo(_ json: String) throws -> [AnyHashable: Any] {
        let object = try ContractSamples.jsonObject(from: json)
        return Dictionary(uniqueKeysWithValues: object.map { (AnyHashable($0.key), $0.value) })
    }

    /// Laurel's payloads are a pack's tap on the side the device's user is on, though they name no booking.
    @Test func laurelsPayloadsRouteByTheRecipientsRole() throws {
        let requested = try userInfo(ContractSamples.pushPackRequested)
        #expect(PushPayload.tap(from: requested) == .pack(id: packID, role: .coach))
        let approved = try userInfo(ContractSamples.pushPackApproved)
        #expect(PushPayload.tap(from: approved) == .pack(id: packID, role: .booker))
        let logName = PushTap.pack(id: "p1", role: .coach).logName
        #expect(logName.contains("pack p1") && logName.contains("coach"))
        #expect(PushPayload.tap(from: requested, coaches: false) == nil, "no pane to lead to in a build without coaches")
    }

    /// What of Laurel's payload the tap is read from: the kind, which is the one Settings' switch for sessions
    /// mutes, the pack's id and the side. Take any of the three away and nothing opens; the pack's coach and the
    /// alert are not read; a booking named beside the pack makes it the booking's.
    @Test func theTapIsReadFromLaurelsKindPackAndSide() throws {
        let sample = try userInfo(ContractSamples.pushPackRequested)
        let keys = AppConfig.Push.Payload.self
        let kind = try #require(sample[keys.kind] as? String)
        #expect(NotificationKind(rawValue: kind) == .bookingUpdate, "a pack's push is muted with the sessions' updates")
        #expect(NotificationKind.offered.contains(.bookingUpdate))

        for key in [keys.kind, keys.packID, keys.recipientRole] {
            var without = sample
            without[key] = nil
            #expect(PushPayload.tap(from: without) == nil, "\(key)")
        }
        var bare = sample
        bare["coachId"] = nil
        bare["aps"] = nil
        #expect(bare.count == 3 && PushPayload.tap(from: bare) == .pack(id: packID, role: .coach), "three keys make the tap")
        var newerKind = sample
        newerKind[keys.kind] = "pack_reminder"
        #expect(PushPayload.tap(from: newerKind) == nil, "a kind this build does not know opens nothing")
        var withBooking = sample
        withBooking[keys.bookingID] = "b1"
        #expect(PushPayload.tap(from: withBooking) == .booking(id: "b1", role: .coach), "named beside a booking, the booking's")
    }

    /// Without the side, or with neither a pack nor a booking, nothing opens; a payload that names both is the
    /// booking's, and a booking's push reads as before.
    @Test func aPayloadMissingItsSideOrItsSubjectOpensNothing() throws {
        let keys = AppConfig.Push.Payload.self
        #expect(PushPayload.tap(from: [keys.kind: keys.bookingUpdate, keys.packID: packID]) == nil)
        #expect(PushPayload.tap(from: [keys.kind: keys.bookingUpdate, keys.recipientRole: "coach"]) == nil)
        #expect(PushPayload.tap(from: [keys.kind: keys.bookingUpdate, keys.packID: "", keys.recipientRole: "coach"]) == nil)
        let newer: [AnyHashable: Any] = [keys.kind: keys.bookingUpdate, keys.packID: "p1", keys.recipientRole: "operator"]
        #expect(PushPayload.tap(from: newer) == .pack(id: "p1", role: .unknown("operator")))
        let both: [AnyHashable: Any] = [keys.kind: keys.bookingUpdate, keys.bookingID: "b1", keys.packID: "p1",
                                        keys.recipientRole: "booker"]
        #expect(PushPayload.tap(from: both) == .booking(id: "b1", role: .booker))
        let session = try userInfo(ContractSamples.pushBookingApproved)
        #expect(PushPayload.tap(from: session) == .booking(id: "b00c1e00-0000-4000-8000-000000000001", role: .booker))
    }

    /// A tapped pack notification goes where the inbox's card goes: through the pack's notice opener, as news.
    @Test func aTappedPackNotificationOpensItsPane() async {
        let notices = SpyPackNoticeOpener()
        let sessions = SpyBookingNoticeOpener()
        harness.coordinator.packNotices = notices
        harness.coordinator.bookingNotices = sessions

        harness.coordinator.handleTap(.pack(id: packID, role: .coach))
        await harness.coordinator.openPendingTap()

        #expect(notices.opened == [.init(role: .coach, packID: packID, source: "a notification")])
        #expect(sessions.opened.isEmpty && harness.coordinator.pendingTap == nil && harness.events.fetchedEventIDs.isEmpty)
        #expect(harness.logs(.info).mentioning("tapped for pack \(packID) as the coach").count == 1)
    }

    /// Tapped before the session was restored, it waits like a reminder's.
    @Test func aTapBeforeTheSessionIsRestoredWaitsForIt() async {
        let notices = SpyPackNoticeOpener()
        harness.coordinator.packNotices = notices
        harness.identity.currentUserID = nil

        harness.coordinator.handleTap(.pack(id: packID, role: .booker))
        await harness.coordinator.openPendingTap()
        #expect(notices.opened.isEmpty && harness.coordinator.pendingTap == .pack(id: packID, role: .booker))

        harness.identity.currentUserID = TestFixtures.user.id
        await harness.coordinator.openPendingTap()
        #expect(notices.opened.map { $0.role } == [.booker] && harness.coordinator.pendingTap == nil)
    }
}
