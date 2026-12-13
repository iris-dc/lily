import Foundation
import Testing
@testable import lily

/// The routes of a new time and of the notes as the remote repository asks them: method, path and body, and what
/// each refusal becomes.
@MainActor
struct SessionChangeRequestTests {
    private let client = FakeAPIClient()
    private let booking = Booking.fixture()
    private let start = Date(timeIntervalSince1970: 1_800_086_400)

    private var bookings: RemoteBookingRepository { RemoteBookingRepository(client: client) }
    private var paths: [String] { client.requests.map { "\($0.method.rawValue) \($0.path)" } }

    private func refuse(_ status: Int, _ code: String) {
        client.error = APIError.http(status: status, body: APIErrorBody(code: code, message: "m"))
    }

    /// Each answer names the proposal its caller saw; the withdrawal is the proposer's own and names nothing.
    @Test func aNewTimeAndItsAnswersUseTheirRoutes() async throws {
        client.responses = [booking, booking, booking, booking]

        #expect(try await bookings.propose(id: "b1", startsAt: start) == booking)
        _ = try await bookings.acceptProposal(id: "b1", proposalID: "p1")
        _ = try await bookings.declineProposal(id: "b1", proposalID: "p2")
        _ = try await bookings.withdrawProposal(id: "b1")

        #expect(paths == ["POST /api/bookings/b1/proposal", "POST /api/bookings/b1/proposal/accept",
                          "POST /api/bookings/b1/proposal/decline", "DELETE /api/bookings/b1/proposal"])
        #expect(client.requests[0].body as? ProposeTimePayload == ProposeTimePayload(startsAt: start))
        let accepted = try #require(client.requests[1].body as? ProposalAnswerPayload)
        let declined = try #require(client.requests[2].body as? ProposalAnswerPayload)
        #expect(accepted.proposalId == "p1" && declined.proposalId == "p2")
        #expect(try ContractSamples.jsonObject(of: accepted, as: String.self) == ["proposalId": "p1"])
        #expect(client.requests[3].body == nil, "the withdrawal says nothing more")
        #expect(client.requests.allSatisfy { $0.queryItems.isEmpty })
    }

    /// An answer that names no proposal has no body at all, as before an answer could name one.
    @Test func anAnswerThatNamesNoProposalSendsNoBody() async throws {
        client.responses = [booking, booking]

        _ = try await bookings.acceptProposal(id: "b1", proposalID: nil)
        _ = try await bookings.declineProposal(id: "b1", proposalID: nil)

        #expect(paths == ["POST /api/bookings/b1/proposal/accept", "POST /api/bookings/b1/proposal/decline"])
        #expect(client.requests.allSatisfy { $0.body == nil })
        #expect(ProposalAnswerPayload(proposalID: nil) == nil)
    }

    /// The notes are taken down by a `DELETE` of their route, and the starts a booking could move to are read
    /// from the booking's own route with the range the coach's slots take.
    @Test func theRemovalOfTheNotesAndTheMoveSlotsUseTheirRoutes() async throws {
        let tuesday = CoachTime.day("2026-12-08")
        let slots = CoachSlots(timeZone: "Europe/Berlin", stepMinutes: 30, from: tuesday, days: 7, slots: [])
        client.responses = [booking, slots]

        #expect(try await bookings.removeNotes(id: "b1") == booking)
        #expect(try await bookings.moveSlots(bookingID: "b1", from: tuesday, days: 7) == slots)

        #expect(paths == ["DELETE /api/bookings/b1/notes", "GET /api/bookings/b1/slots"])
        #expect(client.requests[0].body == nil && client.requests[0].queryItems.isEmpty)
        #expect(client.requests[1].queryItems == [URLQueryItem(name: "from", value: "2026-12-08"),
                                                  URLQueryItem(name: "days", value: "7")])
    }

    /// The removal fails as a write of the booking does; the read as a read of it, since the route is one.
    @Test func theRemovalAndTheMoveSlotsMapTheirRefusals() async {
        refuse(403, "FORBIDDEN")
        await #expect(throws: AppError.notYourBooking) { try await bookings.removeNotes(id: "b1") }
        await #expect(throws: AppError.notYourBooking) { try await moveSlots() }
        refuse(404, "BOOKING_NOT_FOUND")
        await #expect(throws: AppError.bookingNotFound) { try await bookings.removeNotes(id: "b1") }
        await #expect(throws: AppError.bookingNotFound) { try await moveSlots() }
        refuse(409, "TRY_AGAIN")
        await #expect(throws: AppError.tryAgain) { try await bookings.removeNotes(id: "b1") }
        refuse(400, "VALIDATION_FAILED")
        await #expect(throws: AppError.bookingsUnavailable) { try await moveSlots(days: 15) }
        client.error = APIError.http(status: 500, body: nil)
        await #expect(throws: AppError.bookingActionFailed) { try await bookings.removeNotes(id: "b1") }
        await #expect(throws: AppError.bookingsUnavailable) { try await moveSlots() }
        client.error = URLError(.notConnectedToInternet)
        await #expect(throws: AppError.network) { try await moveSlots() }
    }

    private func moveSlots(days: Int = 7) async throws -> CoachSlots {
        try await bookings.moveSlots(bookingID: "b1", from: CoachTime.day("2026-12-08"), days: days)
    }

    @Test func theNotesArePutTrimmedAndWithoutABlankHomework() async throws {
        client.responses = [booking, booking]
        let full = SessionNotesDraft(summary: " We worked on the serve. ", homework: "Fifty tosses a day.\n")
        let bare = SessionNotesDraft(summary: "We worked on the serve.", homework: "  ")

        #expect(try await bookings.saveNotes(id: "b1", full) == booking)
        _ = try await bookings.saveNotes(id: "b1", bare)

        #expect(paths == ["PUT /api/bookings/b1/notes", "PUT /api/bookings/b1/notes"])
        let first = try #require(client.requests[0].body as? SessionNotesPayload)
        #expect(first.summary == "We worked on the serve." && first.homework == "Fifty tosses a day.")
        let second = try #require(client.requests[1].body as? SessionNotesPayload)
        #expect(try ContractSamples.jsonObject(of: second, as: String.self) == ["summary": "We worked on the serve."])
    }

    /// `nonisolated`: `@Test(arguments:)` reads it off the main actor.
    nonisolated private static let proposalRefusals: [(code: String, expected: AppError)] = [
        ("PROPOSAL_EXISTS", .proposalExists), ("SLOT_UNAVAILABLE", .slotUnavailable), ("BOOKING_STARTED", .bookingStarted),
        ("BOOKING_NOT_ACTIVE", .bookingNotActive), ("TRY_AGAIN", .tryAgain), ("BOOKING_NOT_FOUND", .bookingNotFound),
        ("FORBIDDEN", .notYourBooking), ("VALIDATION_FAILED", .bookingActionFailed), ("ACCOUNT_SUSPENDED", .accountSuspended),
    ]

    /// The code names the refusal, whatever status carries it.
    @Test(arguments: proposalRefusals)
    func aNewTimesRefusalsBecomeTheirErrors(testCase: (code: String, expected: AppError)) async {
        refuse(409, testCase.code)
        await #expect(throws: testCase.expected) { try await bookings.propose(id: "b1", startsAt: start) }
    }

    @Test func theAnswersMapTheirRefusals() async {
        refuse(404, "PROPOSAL_NOT_FOUND")
        await #expect(throws: AppError.proposalNotFound) { try await bookings.acceptProposal(id: "b1") }
        await #expect(throws: AppError.proposalNotFound, "another proposal stands in place of the one it names") {
            try await bookings.declineProposal(id: "b1", proposalID: "p1")
        }
        refuse(409, "BOOKING_STARTED")
        await #expect(throws: AppError.bookingStarted) { try await bookings.acceptProposal(id: "b1") }
        refuse(409, "BOOKING_NOT_ACTIVE")
        await #expect(throws: AppError.bookingNotActive) { try await bookings.acceptProposal(id: "b1") }
        refuse(403, "FORBIDDEN")
        await #expect(throws: AppError.notYourBooking) { try await bookings.acceptProposal(id: "b1") }
        await #expect(throws: AppError.notYourBooking) { try await bookings.declineProposal(id: "b1") }
        await #expect(throws: AppError.notYourBooking) { try await bookings.withdrawProposal(id: "b1") }
        refuse(404, "BOOKING_NOT_FOUND")
        await #expect(throws: AppError.bookingNotFound) { try await bookings.declineProposal(id: "b1") }
        await #expect(throws: AppError.bookingNotFound) { try await bookings.withdrawProposal(id: "b1") }
    }

    @Test func theNotesMapTheirRefusals() async {
        let draft = SessionNotesDraft(summary: "Serve")
        refuse(409, "BOOKING_NOT_ENDED")
        await #expect(throws: AppError.bookingNotEnded) { try await bookings.saveNotes(id: "b1", draft) }
        refuse(409, "BOOKING_NOT_ACTIVE")
        await #expect(throws: AppError.bookingNotActive) { try await bookings.saveNotes(id: "b1", draft) }
        refuse(400, "CONTENT_REJECTED")
        await #expect(throws: AppError.contentRejected) { try await bookings.saveNotes(id: "b1", draft) }
        refuse(400, "VALIDATION_FAILED")
        await #expect(throws: AppError.bookingActionFailed) { try await bookings.saveNotes(id: "b1", draft) }
        refuse(403, "FORBIDDEN")
        await #expect(throws: AppError.notYourBooking) { try await bookings.saveNotes(id: "b1", draft) }
    }

    /// A failure without a code of its own reads as the booking's own fallback, which the writer reads back.
    @Test func everyRouteFallsBackToTheBookingsOwnFailure() async {
        let draft = SessionNotesDraft(summary: "Serve")
        client.error = APIError.http(status: 500, body: nil)
        await #expect(throws: AppError.bookingActionFailed) { try await bookings.propose(id: "b1", startsAt: start) }
        await #expect(throws: AppError.bookingActionFailed) { try await bookings.acceptProposal(id: "b1") }
        await #expect(throws: AppError.bookingActionFailed) { try await bookings.declineProposal(id: "b1") }
        await #expect(throws: AppError.bookingActionFailed) { try await bookings.withdrawProposal(id: "b1") }
        await #expect(throws: AppError.bookingActionFailed) { try await bookings.saveNotes(id: "b1", draft) }
        client.error = URLError(.notConnectedToInternet)
        await #expect(throws: AppError.network) { try await bookings.propose(id: "b1", startsAt: start) }
        await #expect(throws: AppError.network) { try await bookings.saveNotes(id: "b1", draft) }
    }
}
