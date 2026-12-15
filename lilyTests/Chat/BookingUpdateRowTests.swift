import Foundation
import Testing
@testable import lily

/// The `booking_update` row of a conversation: the contract's JSON decoded for each event, an event or a side a
/// newer backend names kept by name, a row without the new fields still read, a system row the timeline shows
/// only with its booking and in a build with coaches, the plain line of an update this build cannot name, and a
/// reason for the coaches lists to read again when it arrives live.
@MainActor
struct BookingUpdateRowTests {
    private typealias Samples = ContractSamples

    private func row(_ json: String) throws -> ChatMessage {
        try Samples.decode(ChatMessage.self, from: json)
    }

    @Test func eachEventDecodesWithWhatItCarries() throws {
        let approved = try row(Samples.bookingApprovedRow)
        #expect(approved.kind == .bookingUpdate && approved.kind.wireName == "booking_update" && approved.isSystem)
        #expect(approved.senderUserId == "sub-7" && approved.text == nil && approved.clientMessageId == nil)
        let booking = try #require(approved.booking)
        #expect(booking.event == .approved && booking.bookingId == "b00c1e00-0000-4000-8000-000000000001")
        #expect(booking.offerName == "Private lesson" && booking.minutes == 60)
        #expect(booking.startsAt == APIJSONCoding.parseInstant("2026-09-26T16:00:00Z"))
        #expect(booking.endsAt == APIJSONCoding.parseInstant("2026-09-26T17:00:00Z"))
        #expect(booking.locationName == "Tennis Club Tiergarten" && booking.meetingPoint == "clubhouse door, court 3")
        #expect(booking.latitude == 52.5183 && booking.longitude == 13.3398 && booking.cancelledBy == nil)
        let spot = Coordinate(latitude: 52.5183, longitude: 13.3398)
        #expect(booking.place == EventLocation(name: "Tennis Club Tiergarten", coordinate: spot))

        let declined = try #require(try row(Samples.bookingDeclinedRow).booking)
        #expect(declined.event == .declined && declined.place == nil && declined.locationName == nil)
        #expect(declined.meetingPoint == nil && declined.cancelledBy == nil)

        let cancelled = try row(Samples.bookingCancelledRow)
        #expect(cancelled.senderUserId == "sub-2" && cancelled.senderName == "Piotr")
        #expect(cancelled.booking?.event == .cancelled && cancelled.booking?.cancelledBy == .booker)
        let byCoach = try row(Samples.bookingCancelledByCoachRow)
        #expect(byCoach.senderUserId == "sub-7" && byCoach.booking?.cancelledBy == .coach)
    }

    @Test func theKindAndTheEventsRoundTripThroughTheirWireNames() throws {
        #expect(MessageKind(wireName: "booking_update") == .bookingUpdate && MessageKind.known.contains(.bookingUpdate))
        #expect(!MessageKind.bookingUpdate.isWrittenByMember && !MessageKind.bookingUpdate.isTournamentNote)
        #expect(MessageKind.bookingUpdate.isBookingNote && MessageKind.bookingRequested.isBookingNote)
        #expect(!MessageKind.text.isBookingNote && !MessageKind.eventCreated.isBookingNote)
        #expect(!MessageKind.unknown("booking_moved").isBookingNote, "a kind this build does not know is no booking's")

        let names = ["approved", "declined", "cancelled", "time_proposed", "time_accepted", "time_declined",
                     "time_withdrawn", "notes", "expired", "withdrawn"]
        #expect(BookingEvent.known.map(\.wireName) == names)
        #expect(BookingEvent(wireName: "approved") == .approved && BookingEvent(wireName: "cancelled") == .cancelled)
        let json = try #require(String(bytes: try JSONEncoder().encode(BookingEvent.known), encoding: .utf8))
        let quoted = names.map { #""\#($0)""# }.joined(separator: ",")
        #expect(json == "[\(quoted)]")
        #expect(try JSONDecoder().decode([BookingEvent].self, from: Data(json.utf8)) == BookingEvent.known)
    }

    /// A later phase names more events (packs of sessions) and an operator may cancel: both decode and go back
    /// out as they came.
    @Test func anEventOrASideANewerBackendNamesIsKeptByName() throws {
        let newer = try row(Samples.bookingNewerUpdateRow)
        let event = try #require(newer.booking?.event)
        #expect(newer.kind == .bookingUpdate && event == .unknown("pack_approved"))
        #expect(event.isUnknown && event.wireName == "pack_approved" && event.title == nil && !event.settlesTheSession)
        let encoded = try Samples.jsonObject(of: newer)
        let payload = try #require(encoded["booking"] as? [String: Any])
        #expect(payload["event"] as? String == "pack_approved")

        let byOperator = try row(Samples.bookingCancelledByOperatorRow)
        #expect(byOperator.booking?.event == .cancelled && byOperator.booking?.cancelledBy == .unknown("operator"))
    }

    /// A request's row, and an update from a backend that sends today's four keys alone, decode with nothing new
    /// in them; a request goes back out without a key it did not come with.
    @Test func aRowWithoutTheNewFieldsDecodesAsBefore() throws {
        let request = try row(Samples.bookingRequestedRow)
        let old = try #require(request.booking)
        #expect(old.event == nil && old.locationName == nil && old.latitude == nil && old.longitude == nil)
        #expect(old.meetingPoint == nil && old.cancelledBy == nil && old.place == nil)
        #expect(old.proposedStartsAt == nil && old.proposedEndsAt == nil && old.proposedTime == nil)
        #expect(old.endsAt == APIJSONCoding.parseInstant("2026-09-26T17:00:00Z"), "the end is the start plus the minutes")
        let encoded = try Samples.jsonObject(of: request)
        let payload = try #require(encoded["booking"] as? [String: Any])
        #expect(Set(payload.keys) == ["bookingId", "offerName", "minutes", "startsAt"])

        let bare = try row(Samples.bookingRequestedRow.replacingOccurrences(of: "booking_requested", with: "booking_update"))
        #expect(bare.kind == .bookingUpdate && bare.booking?.event == nil && bare.booking?.updateTitle == nil)
    }

    /// A system row between its neighbours, whatever the event, an unknown one included (its line still leads to
    /// the session); hidden without its booking, from a blocked sender and in a build without coaches.
    @Test func theTimelineShowsItOnlyWithItsBookingAndInABuildWithCoaches() throws {
        let samples = [Samples.bookingApprovedRow, Samples.bookingCancelledRow, Samples.bookingNewerUpdateRow]
        for update in try samples.map(row) {
            let line = ChatMessage.fixture(id: "01ARYZ6S41TSV4RRFFQ69G5FC0",
                                           senderUserID: update.senderUserId,
                                           sentAt: update.sentAt + 60)
            let rows = timeline([update, line])
            #expect(rows.count == 3 && rows[1] == .system(update), "the day, the update, the message after it")
            guard case .message(let after)? = rows.last else {
                Issue.record("the message after the update is a bubble")
                continue
            }
            #expect(after.isFirstInRun, "a system row joins no run")

            let hidden = timeline([update, line], showsBookings: false)
            #expect(hidden.count == 2 && !hidden.contains(.system(update)), "a build without coaches draws no card")
            #expect(timeline([update], blocked: [update.senderUserId]).isEmpty)

            let tombstone = update.markingDeleted()
            #expect(tombstone.booking == nil && tombstone.kind == .bookingUpdate)
            #expect(timeline([tombstone]).isEmpty, "a card about nothing")
        }
    }

    /// An update this build cannot name is the one booking row drawn as a line, which says only that the session
    /// changed. Arriving live, any update marks the coaches' lists stale.
    @Test func anUpdateThisBuildCannotNameReadsAsOneLineAndAnyMarksTheCoachesListsStale() throws {
        let events = ChangeTracker()
        let tournaments = ChangeTracker()
        let coaches = ChangeTracker()
        let links = SystemRowLinks(events: FakeEventRepository(),
                                   tournaments: FakeTournamentRepository(),
                                   eventChanges: events,
                                   tournamentChanges: tournaments,
                                   coachChanges: coaches)
        let content = SystemRowContent(links: links, groupID: "d1", logger: SpyLogger())
        let newer = try row(Samples.bookingNewerUpdateRow)
        #expect(content.text(for: newer) == "Session updated")
        #expect(content.text(for: newer.markingDeleted()) == "Session updated", "a row without its booking names nothing")

        content.recordChange(for: .bookingUpdate)
        #expect(coaches.version == 1 && events.version == 0 && tournaments.version == 0)
        content.recordChange(for: .bookingRequested)
        content.recordChange(for: .text)
        #expect(coaches.version == 2 && events.version == 0 && tournaments.version == 0)
    }

    private func timeline(_ messages: [ChatMessage], blocked: Set<String> = [], showsBookings: Bool = true) -> [ChatRow] {
        ChatTimeline.rows(ChatTimeline.Input(messages: messages,
                                             blockedUserIDs: blocked,
                                             currentUserID: "sub-9",
                                             showsBookings: showsBookings))
    }
}
