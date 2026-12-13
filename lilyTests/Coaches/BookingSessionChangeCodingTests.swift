import Foundation
import Testing
@testable import lily

/// A booking's proposed new time and its notes on the wire: optional both ways, so a backend without them is read
/// as before and nothing absent is ever sent as `null`.
struct BookingSessionChangeCodingTests {
    private func instant(_ text: String) -> Date? {
        APIJSONCoding.parseInstant(text)
    }

    @Test func aBookingWithoutAProposalOrNotesDecodesAsBefore() throws {
        for json in [ContractSamples.booking, ContractSamples.cancelledBooking] {
            let booking = try ContractSamples.decode(Booking.self, from: json)
            #expect(booking.proposal == nil && booking.notes == nil)
            #expect(booking.standingProposal(now: .distantPast) == nil)
        }
        let page = try ContractSamples.decode(Page<Booking>.self, from: ContractSamples.bookingList)
        #expect(page.items.count == 2 && page.items.allSatisfy { $0.proposal == nil && $0.notes == nil })
    }

    @Test func aProposalDecodesEveryField() throws {
        let booking = try ContractSamples.decode(Booking.self, from: ContractSamples.bookingWithProposal)
        let proposal = try #require(booking.proposal)

        #expect(proposal.id == "9e771e00-0000-4000-8000-000000000001" && proposal.by == .coach)
        #expect(proposal.startsAt == instant("2026-12-12T12:00:00Z") && proposal.endsAt == instant("2026-12-12T13:00:00Z"))
        #expect(proposal.createdAt == instant("2026-12-10T08:30:00Z"))
        #expect(booking.startsAt == instant("2026-12-12T11:00:00Z") && booking.status == .approved && booking.notes == nil)
        let before = try #require(instant("2026-12-11T09:00:00Z"))
        #expect(booking.standingProposal(now: before) == proposal)
        #expect(booking.mustAnswerProposal(as: .booker, now: before) && booking.canWithdrawProposal(as: .coach, now: before))
    }

    @Test func notesDecodeWithAndWithoutTheirOptionalParts() throws {
        let booking = try ContractSamples.decode(Booking.self, from: ContractSamples.bookingWithNotes)
        let notes = try #require(booking.notes)

        #expect(notes.summary == "We worked on your backhand." && notes.homework == "Ten minutes of shadow swings a day.")
        #expect(notes.writtenAt == instant("2026-12-01T20:00:00Z") && notes.updatedAt == instant("2026-12-02T08:00:00Z"))
        #expect(booking.proposal == nil && booking.reviewed)

        let bare = try ContractSamples.decode(BookingNotes.self, from: ContractSamples.bareNotes)
        #expect(bare.summary == notes.summary && bare.homework == nil && bare.updatedAt == nil)
        #expect(bare.writtenAt == notes.writtenAt)
    }

    /// A side a newer backend names is kept by name: the proposal still decodes, and is nobody's to answer here.
    @Test func aProposalByAnUnseenSideStillDecodes() throws {
        let json = ContractSamples.bookingWithProposal
            .replacingOccurrences(of: #""by":"coach""#, with: #""by":"operator","reason":"court closed""#)
        let booking = try ContractSamples.decode(Booking.self, from: json)
        let before = try #require(instant("2026-12-11T09:00:00Z"))

        #expect(booking.proposal?.by == .unknown("operator") && booking.standingProposal(now: before) != nil)
        for side in [BookingRole.booker, .coach] {
            #expect(!booking.mustAnswerProposal(as: side, now: before) && !booking.canWithdrawProposal(as: side, now: before))
            #expect(!booking.canPropose(as: side, now: before), "one proposal at a time, whoever made it")
        }
    }

    /// Both travel as the backend sends them, and a booking without them carries neither key.
    @Test func aBookingEncodesItsProposalAndNotesAndOmitsThemWhenAbsent() throws {
        let plain = try ContractSamples.jsonObject(of: Booking.fixture())
        #expect(plain["proposal"] == nil && plain["notes"] == nil)

        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let moved = Booking.fixture(startsAt: start).approving(at: start - .day).proposed(by: .booker, movingBy: .hour)
        let withProposal = try ContractSamples.jsonObject(of: moved)
        let proposal = try #require(withProposal["proposal"] as? [String: Any])
        #expect(Set(proposal.keys) == ["id", "startsAt", "endsAt", "by", "createdAt"])
        #expect(proposal["by"] as? String == "booker" && withProposal["notes"] == nil)

        let noted = moved.writingNotes(SessionNotesDraft(summary: " Footwork "), at: start + 2 * .hour)
        let withNotes = try ContractSamples.jsonObject(of: noted)
        let notes = try #require(withNotes["notes"] as? [String: Any])
        #expect(Set(notes.keys) == ["summary", "writtenAt"] && notes["summary"] as? String == "Footwork")
        let text = try #require(String(bytes: try APIJSONCoding.makeEncoder().encode(noted), encoding: .utf8))
        let roundTrip = try ContractSamples.decode(Booking.self, from: text)
        #expect(roundTrip == noted, "a round trip keeps both")
    }

    @Test func theRequestBodiesAreTheContracts() throws {
        let start = try #require(instant("2026-12-12T12:00:00Z"))
        let proposal = try ContractSamples.jsonObject(of: ProposeTimePayload(startsAt: start))
        #expect(Set(proposal.keys) == ["startsAt"])
        #expect((proposal["startsAt"] as? String).flatMap(instant) == start)

        let draft = SessionNotesDraft(summary: "  We worked on the serve.\n", homework: " Toss fifty balls a day. ")
        let full = try ContractSamples.jsonObject(of: SessionNotesPayload(draft: draft), as: String.self)
        #expect(full == ["summary": "We worked on the serve.", "homework": "Toss fifty balls a day."])

        let withoutHomework = SessionNotesPayload(draft: SessionNotesDraft(summary: "We worked on the serve.", homework: " \n "))
        let bare = try ContractSamples.jsonObject(of: withoutHomework, as: String.self)
        #expect(bare == ["summary": "We worked on the serve."], "a blank homework is omitted, never null")
    }

    @Test func theRoutesAndLimitsAreTheContracts() {
        let paths = AppConfig.API.Paths.self
        #expect(paths.bookingProposal(id: "b") == "/api/bookings/b/proposal")
        #expect(paths.bookingProposalAccept(id: "b") == "/api/bookings/b/proposal/accept")
        #expect(paths.bookingProposalDecline(id: "b") == "/api/bookings/b/proposal/decline")
        #expect(paths.bookingNotes(id: "b") == "/api/bookings/b/notes")
        #expect(AppConfig.Coaches.notesSummaryLimit == 1000 && AppConfig.Coaches.notesHomeworkLimit == 600)
    }
}
