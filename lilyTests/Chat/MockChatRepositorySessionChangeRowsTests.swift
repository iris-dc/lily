import Foundation
import Testing
@testable import lily

/// The rows a mock conversation carries for a new time and for the notes, as the backend posts them: a proposal
/// from whoever proposed, what became of it from whoever acted, the notes from the coach; each once, in the order
/// things happened. They are read off the coaches world, which keeps every proposed time that was answered, so
/// a conversation tells the same whether or not it was read while the proposal stood.
@MainActor
struct MockChatRepositorySessionChangeRowsTests {
    private static let caller = TestFixtures.user.id
    private static let marta = MockCoachFixtures.martaID
    private static let newTimeID = MockCoachFixtures.callerNewTimeBookingID
    private static let earlier = ["request", "approved", "request", "approved", "notes", "request", "approved"]

    /// What a row is, in a word: `request`, or the event of an update.
    private func names(_ rows: [ChatMessage]) -> [String] {
        rows.map { $0.kind == .bookingRequested ? "request" : $0.booking?.event?.wireName ?? "?" }
    }

    /// Marta's proposal stands in the conversation after the approval of the session it would move, as her row,
    /// with the session's time and the proposed one; her notes stand where she wrote them, between the bookings.
    @Test func aStandingProposalAndTheNotesAreRowsOfTheConversation() async throws {
        let talk = MockConversations()
        let session = try #require(talk.world.mock.storedBookings[Self.newTimeID])
        let proposal = try #require(session.proposal)
        let noted = try #require(talk.world.mock.storedBookings[MockCoachFixtures.callerNotedBookingID])

        let rows = try await talk.rows(with: Self.marta)
        #expect(names(rows) == Self.earlier + ["time_proposed", "request"])
        #expect(rows.map(\.sentAt) == rows.map(\.sentAt).sorted() && rows.map(\.id) == rows.map(\.id).sorted())

        let proposed = rows[7]
        #expect(proposed.kind == .bookingUpdate && proposed.isSystem && proposed.text == nil && proposed.clientMessageId == nil)
        #expect(proposed.senderUserId == Self.marta && proposed.senderName == session.coachName)
        let card = try #require(proposed.booking)
        #expect(card.bookingId == session.id && card.event == .timeProposed && card.offerName == session.offer.name)
        #expect(card.startsAt == session.startsAt && card.endsAt == session.endsAt, "the time it would replace")
        #expect(card.proposedStartsAt == proposal.startsAt && card.proposedEndsAt == proposal.endsAt)
        #expect(card.place == nil && card.meetingPoint == nil && card.cancelledBy == nil)
        #expect(rows.bookingSide(of: Self.caller, reading: proposed) == .booker, "the caller reads it as the one who booked")

        let notes = rows[4]
        #expect(notes.kind == .bookingUpdate && notes.senderUserId == Self.marta && notes.text == nil)
        #expect(notes.booking?.bookingId == noted.id && notes.booking?.event == .notes)
        #expect(notes.booking?.startsAt == noted.startsAt && notes.booking?.place == nil)
        #expect(notes.bookingSide(of: Self.caller) == .booker)

        #expect(try await talk.rows(with: Self.marta) == rows, "each row once, however often read")
    }

    /// A row is placed at the moment it happened, where the world says when, and speaks of the start the session
    /// had then: the request and its approval of the hour that was asked for, whatever it moved to since. A
    /// proposal's row keeps its key once the proposal is answered, so it is posted once.
    @Test func aBookingsRowsArePlacedWhenTheyHappenedAndSpeakOfTheStartTheyKnew() throws {
        let world = MockCoachWorld()
        let moment = world.clock.now
        let session = try #require(world.mock.storedBookings[Self.newTimeID])
        let proposal = try #require(session.proposal)
        let noted = try #require(world.mock.storedBookings[MockCoachFixtures.callerNotedBookingID])
        let approvedAt = try #require(session.answeredAt)

        let moving = MockBookingRows(booking: session, invitation: nil, ended: []).postings(at: moment)
        #expect(moving.map(\.row.name) == ["request", "approved", "time_proposed"])
        #expect(moving.map(\.at) == [session.createdAt, approvedAt, proposal.createdAt])
        #expect(moving.map(\.key) == ["\(session.id)#request", "\(session.id)#approved",
                                      "\(session.id)#time_proposed#\(proposal.id)"])
        let written = MockBookingRows(booking: noted, invitation: nil, ended: []).postings(at: moment)
        let answeredAt = try #require(noted.answeredAt)
        let writtenAt = try #require(noted.notes?.writtenAt)
        #expect(written.map(\.row.name) == ["request", "approved", "notes"])
        #expect(written.map(\.at) == [noted.createdAt, answeredAt, writtenAt])

        let later = moment + .hour
        let taken = EndedProposal(proposal: proposal,
                                  replacedStartsAt: session.startsAt,
                                  event: .timeAccepted,
                                  by: .booker,
                                  at: later,
                                  confirmedARequest: false)
        let moved = MockBookingRows(booking: session.acceptingProposal(at: later), invitation: nil, ended: [taken])
            .postings(at: later)
        #expect(moved.map(\.row.name) == ["request", "approved", "time_proposed", "time_accepted"])
        #expect(moved.map(\.at) == [session.createdAt, approvedAt, proposal.createdAt, later])
        #expect(moved.map(\.payload?.startsAt) == [session.startsAt, session.startsAt, session.startsAt, proposal.startsAt])
        #expect(moved.prefix(3).map(\.key) == moving.map(\.key) && moved.last?.key.hasSuffix(proposal.id) == true)
    }

    /// The coach's side: Felix's proposal is his row, and notes the coach writes in the run are the coach's,
    /// once, whatever is edited later.
    @Test func theCoachReadsAClientsProposalAndWritesTheNotesRow() async throws {
        let talk = MockConversations(callerIsCoach: true)
        let felix = MockCoachFixtures.personID("Felix")
        let withFelix = try await talk.rows(with: felix)
        #expect(names(withFelix) == ["request", "approved", "time_proposed"])
        let proposed = try #require(withFelix.last)
        #expect(proposed.senderUserId == felix && proposed.senderName == "Felix")
        #expect(proposed.booking?.bookingId == MockCoachFixtures.felixSessionID)
        #expect(withFelix.bookingSide(of: Self.caller, reading: proposed) == .coach, "the caller reads it as the coach")

        let piotr = MockCoachFixtures.personID("Piotr")
        let before = try await talk.rows(with: piotr)
        #expect(names(before) == ["request", "approved", "request", "approved", "request"])
        let finished = MockCoachFixtures.piotrFinishedSessionID
        _ = try await talk.world.mock.saveNotes(id: finished, SessionNotesDraft(summary: "Serve: toss higher."))
        let after = try await talk.rows(with: piotr)
        #expect(names(after) == names(before) + ["notes"] && Array(after.prefix(before.count)) == before)
        #expect(after.last?.senderUserId == Self.caller && after.last?.booking?.bookingId == finished)
        #expect(after.last?.sentAt == talk.world.clock.now && after.last?.bookingSide(of: Self.caller) == .coach)

        _ = try await talk.world.mock.saveNotes(id: finished, SessionNotesDraft(summary: "Serve.", homework: "Fifty tosses."))
        #expect(try await talk.rows(with: piotr) == after, "an edit tells nobody")
    }

    /// The notes' row stays in a conversation that showed it when the coach takes the notes down, as the
    /// backend's row does.
    @Test func aNotesRowThatStoodStaysWhenTheNotesAreTakenDown() async throws {
        let talk = MockConversations(callerIsCoach: true)
        let piotr = MockCoachFixtures.personID("Piotr")
        let finished = MockCoachFixtures.piotrFinishedSessionID
        _ = try await talk.world.mock.saveNotes(id: finished, SessionNotesDraft(summary: "Serve: toss higher."))
        let told = try await talk.rows(with: piotr)
        #expect(names(told).last == "notes" && told.last?.booking?.bookingId == finished)

        let bare = try await talk.world.mock.removeNotes(id: finished)
        #expect(bare.notes == nil, "the premise: the notes are gone")
        #expect(try await talk.rows(with: piotr) == told, "the row is not taken back")
    }

    /// The caller takes the time Marta proposed: their row says the session stands at the new time, with the
    /// place as an approval's has it, and the approval before it no longer offers the way to the old hour.
    @Test func anAcceptedTimeIsARowFromWhoeverTookIt() async throws {
        let talk = MockConversations()
        let before = try await talk.rows(with: Self.marta)
        talk.world.clock.advance(by: .hour)
        let moved = try await talk.world.mock.acceptProposal(id: Self.newTimeID)

        let after = try await talk.rows(with: Self.marta)
        #expect(names(after) == names(before) + ["time_accepted"] && Array(after.prefix(before.count)) == before)
        let accepted = try #require(after.last)
        #expect(accepted.senderUserId == Self.caller && accepted.sentAt == talk.world.clock.now)
        let card = try #require(accepted.booking)
        #expect(card.event == .timeAccepted && card.startsAt == moved.startsAt && card.endsAt == moved.endsAt)
        #expect(card.place == moved.place && card.meetingPoint == moved.meetingPoint && card.proposedStartsAt == nil)
        let approval = try #require(after.first { $0.booking?.bookingId == Self.newTimeID && $0.booking?.event == .approved })
        #expect(after.supersede(approval) && !after.supersede(accepted) && !before.supersede(approval))
        #expect(try await talk.rows(with: Self.marta) == after, "once")
    }

    /// A conversation first read after the move tells the whole of it: Marta's proposal with the hour it would
    /// replace, then the caller's row that the session stands at the new time. The request and its approval
    /// keep the hour they spoke of, and the cards are the ones a conversation that showed the proposal carries.
    @Test func anAcceptedTimeTheConversationNeverShowedGetsBothRows() async throws {
        let talk = MockConversations()
        let session = try #require(talk.world.mock.storedBookings[Self.newTimeID])
        let moved = try await talk.world.mock.acceptProposal(id: Self.newTimeID)

        let rows = try await talk.rows(with: Self.marta)
        #expect(names(rows) == Self.earlier + ["time_proposed", "request", "time_accepted"])
        let (proposed, accepted) = (rows[7], rows[9])
        #expect(proposed.senderUserId == Self.marta && proposed.booking?.startsAt == session.startsAt)
        #expect(proposed.booking?.proposedStartsAt == moved.startsAt && proposed.booking?.place == nil)
        #expect(accepted.senderUserId == Self.caller && accepted.booking?.startsAt == moved.startsAt)
        #expect(accepted.booking?.place == moved.place && accepted.booking?.proposedStartsAt == nil)
        let ofTheSession = rows.filter { $0.booking?.bookingId == Self.newTimeID }
        #expect(ofTheSession.prefix(2).map(\.booking?.startsAt) == [session.startsAt, session.startsAt],
                "the request and its approval keep the hour that was asked for")
        #expect(rows.supersede(ofTheSession[1]) && !rows.supersede(accepted))
        #expect(try await talk.rows(with: Self.marta) == rows, "once")

        let shown = MockConversations()
        _ = try await shown.rows(with: Self.marta)
        _ = try await shown.world.mock.acceptProposal(id: Self.newTimeID)
        let told = try await shown.rows(with: Self.marta)
        #expect(told.map(\.booking) == rows.map(\.booking), "the same cards in the same order")
    }

    /// The caller turns Marta's proposal down: their row says the proposed time the session will not move to,
    /// and the confirmation before it stands. A conversation first read after that carries the proposal's row
    /// and the decline all the same.
    @Test func aDeclinedTimeIsToldInFullWheneverTheConversationIsFirstRead() async throws {
        let talk = MockConversations()
        let before = try await talk.rows(with: Self.marta)
        let session = try #require(talk.world.mock.storedBookings[Self.newTimeID])
        _ = try await talk.world.mock.declineProposal(id: Self.newTimeID)

        let after = try await talk.rows(with: Self.marta)
        #expect(names(after) == names(before) + ["time_declined"] && Array(after.prefix(before.count)) == before)
        let declined = try #require(after.last)
        #expect(declined.senderUserId == Self.caller && declined.booking?.startsAt == session.startsAt)
        #expect(declined.booking?.proposedStartsAt == session.proposal?.startsAt && declined.booking?.place == nil)
        let approval = try #require(after.first { $0.booking?.bookingId == Self.newTimeID && $0.booking?.event == .approved })
        #expect(!after.supersede(approval), "the session stays where its confirmation says")
        #expect(try await talk.rows(with: Self.marta) == after, "once")

        let unshown = MockConversations()
        _ = try await unshown.world.mock.declineProposal(id: Self.newTimeID)
        let late = try await unshown.rows(with: Self.marta)
        #expect(names(late) == Self.earlier + ["time_proposed", "request", "time_declined"])
        #expect(late[7].senderUserId == Self.marta && late[9].senderUserId == Self.caller)
        #expect(late.map(\.booking) == after.map(\.booking), "the same cards in the same order")
        #expect(try await unshown.rows(with: Self.marta) == late, "once")
    }
}
