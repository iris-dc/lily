import Foundation
import Testing
@testable import lily

/// The `booking_requested` row of a conversation: Laurel's JSON decoded, a system row the timeline draws as a card,
/// hidden once it lost its booking, and a reason for the coaches lists to read again when it arrives live.
@MainActor
struct BookingRequestRowTests {
    private func row() throws -> ChatMessage {
        try ContractSamples.decode(ChatMessage.self, from: ContractSamples.bookingRequestedRow)
    }

    @Test func theRowDecodesLaurelsJsonAndGoesBackOutAsItCame() throws {
        let message = try row()
        #expect(message.kind == .bookingRequested && message.kind.wireName == "booking_requested" && message.isSystem)
        #expect(message.groupId == "d1" && message.senderUserId == "sub-2" && message.senderName == "Piotr")
        #expect(message.text == "First session" && message.clientMessageId == nil && !message.isDeleted)
        let booking = try #require(message.booking)
        #expect(booking.bookingId == "b00c1e00-0000-4000-8000-000000000001" && booking.offerName == "Private lesson")
        #expect(booking.minutes == 60 && booking.startsAt == APIJSONCoding.parseInstant("2026-09-26T16:00:00Z"))
        #expect(booking.endsAt == APIJSONCoding.parseInstant("2026-09-26T17:00:00Z"))

        let wire = try ContractSamples.jsonObject(from: ContractSamples.bookingRequestedRow)
        let encoded = try ContractSamples.jsonObject(of: message)
        #expect(encoded["booking"] as? [String: AnyHashable] == wire["booking"] as? [String: AnyHashable])
        #expect(encoded["kind"] as? String == "booking_requested")

        let noteless = ContractSamples.bookingRequestedRow.replacingOccurrences(of: #""text":"First session","#, with: "")
        #expect(try ContractSamples.decode(ChatMessage.self, from: noteless).text == nil)
    }

    /// A system row: no bubble, no run with its neighbours, nothing to reply to or pin; a tombstone, which has
    /// neither text nor booking, shows nothing.
    @Test func theTimelineShowsItAsASystemRowAndHidesItsTombstone() throws {
        let message = try row()
        let line = ChatMessage.fixture(id: "01ARYZ6S41TSV4RRFFQ69G5FAW", senderUserID: "sub-2", sentAt: message.sentAt + 60)
        let rows = ChatTimeline.rows(ChatTimeline.Input(messages: [message, line], currentUserID: "sub-9"))
        #expect(rows.count == 3 && rows[1] == .system(message))
        #expect(!message.isLiveMemberMessage && !MessageKind.bookingRequested.isWrittenByMember)
        #expect(!MessageKind.bookingRequested.isTournamentNote && MessageKind.known.contains(.bookingRequested))

        let tombstone = message.markingDeleted()
        #expect(tombstone.booking == nil && tombstone.text == nil && tombstone.isDeleted)
        #expect(ChatTimeline.rows(ChatTimeline.Input(messages: [tombstone])).isEmpty)
        #expect(ChatTimeline.rows(ChatTimeline.Input(messages: [message], blockedUserIDs: ["sub-2"])).isEmpty)
    }

    /// The row in one line, for whatever words a message: who asked for which offer.
    @Test func theRowReadsAsOneLineAndMarksTheCoachesListsStale() throws {
        let events = ChangeTracker()
        let tournaments = ChangeTracker()
        let coaches = ChangeTracker()
        let links = SystemRowLinks(events: FakeEventRepository(),
                                   tournaments: FakeTournamentRepository(),
                                   eventChanges: events,
                                   tournamentChanges: tournaments,
                                   coachChanges: coaches)
        let content = SystemRowContent(links: links, groupID: "d1", logger: SpyLogger())
        #expect(content.text(for: try row()) == "Piotr asks for Private lesson")

        content.recordChange(for: .bookingRequested)
        #expect(coaches.version == 1 && events.version == 0 && tournaments.version == 0)
        content.recordChange(for: .text)
        content.recordChange(for: .eventCreated)
        #expect(coaches.version == 1 && events.version == 1)
    }
}
