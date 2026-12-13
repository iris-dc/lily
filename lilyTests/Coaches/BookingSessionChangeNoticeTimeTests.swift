import Foundation
import Testing
@testable import lily

/// The day a notice about a session's change names: by its date on both lines of a proposal, as an agenda does
/// on a notice with one time; a new time accepted as the accept announces it, the session moved already; and
/// the caption of the switch that mutes their pushes.
@MainActor
struct BookingSessionChangeNoticeTimeTests {
    private typealias Samples = ContractSamples

    private static let start = CoachTime.utc("2026-09-26T16:00:00Z")
    private static let proposedStart = CoachTime.utc("2026-09-27T16:00:00Z")
    private static let hours = "18:00\u{2009}–\u{2009}19:00"
    private static let dayBefore = CoachTime.instant("2026-09-25", "12:00")
    private static let dayOfTheSession = CoachTime.instant("2026-09-26", "12:00")

    private var format: SessionTimeFormat {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        return SessionTimeFormat(locale: Locale(identifier: "en_GB"), calendar: calendar)
    }

    private func item(_ json: String) throws -> InboxItem {
        try Samples.decode(InboxItem.self, from: json)
    }

    private func booking(_ json: String) throws -> BookingNoticePayload {
        try #require(try item(json).booking)
    }

    /// A proposal's notice names both its days by the date: "Tomorrow" over "Instead of Sat 26 Sep" would be two
    /// ways to say a day on one card. A notice with one time, a proposal that names none among them, says the
    /// day as an agenda does.
    @Test func aProposalsNoticeNamesBothItsDaysByTheDate() throws {
        let proposed = try booking(Samples.inboxBookingTimeProposed)
        let line = proposed.sessionLine(for: .bookingTimeProposed, now: Self.dayOfTheSession, format: format)
        #expect(line == format.session(from: Self.proposedStart, to: Self.proposedStart + .hour))
        #expect(line.contains("27") && !line.contains("Tomorrow"), "the proposed day by its date: \(line)")
        let replaced = try #require(proposed.replacedTimeLine(for: .bookingTimeProposed, format: format))
        #expect(replaced == "Instead of \(format.session(from: Self.start, to: Self.start + .hour))")
        #expect(replaced.contains("26") && !replaced.contains("Today"), "as the day it would replace: \(replaced)")

        let bare = try booking(Samples.inboxBookingNotes)
        #expect(bare.sessionLine(for: .bookingTimeProposed, now: Self.dayBefore, format: format) == "Tomorrow, \(Self.hours)")
        let taken = proposed.sessionLine(for: .bookingTimeAccepted, now: Self.dayOfTheSession, format: format)
        #expect(taken == "Tomorrow, \(Self.hours)", "one time, one line")
    }

    /// The accept announces the booking as it moved: the session's start is the proposed one already. The
    /// notice reads as one that names the old start beside the new, and goes back out as it came.
    @Test func aNewTimeAcceptedIsReadOffTheSessionThatMoved() throws {
        let moved = try item(Samples.inboxBookingTimeAcceptedMoved)
        let payload = try #require(moved.booking)
        #expect(moved.kind == .bookingTimeAccepted && moved.isVisible)
        #expect(payload.startsAt == Self.proposedStart && payload.proposedStartsAt == Self.proposedStart)
        #expect(payload.endsAt == Self.proposedStart + .hour && payload.shownStart(for: moved.kind) == Self.proposedStart)
        let line = payload.sessionLine(for: moved.kind, now: Self.dayOfTheSession, format: format)
        #expect(line == "Tomorrow, \(Self.hours)" && payload.replacedTimeLine(for: moved.kind, format: format) == nil)
        let fixture = try booking(Samples.inboxBookingTimeAccepted)
        #expect(fixture.sessionLine(for: .bookingTimeAccepted, now: Self.dayOfTheSession, format: format) == line)
        #expect(moved.caption == "Marta Kowalska accepts the new time for Private lesson")

        let wire = try Samples.jsonObject(from: Samples.inboxBookingTimeAcceptedMoved)
        let sent = try #require(try Samples.jsonObject(of: moved)["booking"] as? [String: AnyHashable])
        #expect(sent == wire["booking"] as? [String: AnyHashable])
    }

    /// The switch that mutes the pushes of a booking's updates names them: the new times and the notes beside
    /// the requests, the answers and the cancellations.
    @Test func theSwitchThatMutesThemNamesThem() {
        let caption = AppBranding.Notifications.caption(for: .bookingUpdate)
        for part in ["requests", "answers", "cancellations", "new times", "notes"] {
            #expect(caption.contains(part), "\(part): \(caption)")
        }
    }
}
