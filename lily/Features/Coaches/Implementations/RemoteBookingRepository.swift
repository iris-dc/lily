import Foundation

/// Bookings from the Laurel backend. Failures arrive as `AppError`, ready for the popup.
final class RemoteBookingRepository: BookingRepository {
    private let client: any APIClient

    init(client: any APIClient) {
        self.client = client
    }

    func request(_ request: BookingRequest) async throws -> Booking {
        let call = APIRequest<Booking>.post(AppConfig.API.Paths.coachBookings(id: request.coachID),
                                            body: BookingRequestPayload(request: request))
        return try await send(call, failingWith: .bookingRequestFailed)
    }

    /// The list comes as `{items: [Booking]}` without a cursor.
    func bookings(as role: BookingRole) async throws -> [Booking] {
        let query = [URLQueryItem(name: AppConfig.API.Query.role, value: role.wireName)]
        let page: Page<Booking> = try await send(.get(AppConfig.API.Paths.myBookings, query: query),
                                                 failingWith: .bookingsUnavailable)
        return page.items
    }

    func booking(id: String) async throws -> Booking {
        try await send(.get(AppConfig.API.Paths.booking(id: id)), failingWith: .bookingsUnavailable)
    }

    /// An approval without a message has no body, as before there were messages.
    func approve(id: String, message: String?) async throws -> Booking {
        try await send(.post(AppConfig.API.Paths.bookingApprove(id: id), body: ApproveBookingPayload(message: message)),
                       failingWith: .bookingActionFailed)
    }

    func decline(id: String) async throws -> Booking {
        try await send(.post(AppConfig.API.Paths.bookingDecline(id: id)), failingWith: .bookingActionFailed)
    }

    func cancel(id: String) async throws -> Booking {
        try await send(.post(AppConfig.API.Paths.bookingCancel(id: id)), failingWith: .bookingActionFailed)
    }

    func review(bookingID: String, _ draft: ReviewDraft) async throws -> CoachReview {
        let call = APIRequest<CoachReview>.post(AppConfig.API.Paths.bookingReview(id: bookingID),
                                                body: ReviewPayload(draft: draft))
        return try await send(call, failingWith: .reviewFailed)
    }

    func propose(id: String, startsAt: Date) async throws -> Booking {
        try await send(.post(AppConfig.API.Paths.bookingProposal(id: id), body: ProposeTimePayload(startsAt: startsAt)),
                       failingWith: .bookingActionFailed)
    }

    /// An answer that names no proposal has no body, as before an answer could name one.
    func acceptProposal(id: String, proposalID: String?) async throws -> Booking {
        try await send(.post(AppConfig.API.Paths.bookingProposalAccept(id: id),
                             body: ProposalAnswerPayload(proposalID: proposalID)),
                       failingWith: .bookingActionFailed)
    }

    func declineProposal(id: String, proposalID: String?) async throws -> Booking {
        try await send(.post(AppConfig.API.Paths.bookingProposalDecline(id: id),
                             body: ProposalAnswerPayload(proposalID: proposalID)),
                       failingWith: .bookingActionFailed)
    }

    /// The withdrawal answers the booking too, without its proposal.
    func withdrawProposal(id: String) async throws -> Booking {
        try await send(.delete(AppConfig.API.Paths.bookingProposal(id: id)), failingWith: .bookingActionFailed)
    }

    func saveNotes(id: String, _ draft: SessionNotesDraft) async throws -> Booking {
        try await send(.put(AppConfig.API.Paths.bookingNotes(id: id), body: SessionNotesPayload(draft: draft)),
                       failingWith: .bookingActionFailed)
    }

    /// The removal answers the booking too, without its notes.
    func removeNotes(id: String) async throws -> Booking {
        try await send(.delete(AppConfig.API.Paths.bookingNotes(id: id)), failingWith: .bookingActionFailed)
    }

    /// The answer has the shape of a coach's slots; a failure reads as the bookings' own, since the route is one.
    func moveSlots(bookingID: String, from day: CalendarDay, days: Int) async throws -> CoachSlots {
        try await send(.get(AppConfig.API.Paths.bookingSlots(id: bookingID), query: day.rangeItems(days: days)),
                       failingWith: .bookingsUnavailable)
    }

    /// The shared mapping reads `FORBIDDEN` as a group role's refusal; on a booking route it is the other side's
    /// action (only the coach answers and writes notes, only the booker reviews, nobody answers their own proposal).
    private func send<Response: Decodable>(_ request: APIRequest<Response>,
                                           failingWith fallback: AppError) async throws -> Response {
        do {
            return try await client.send(request, failingWith: fallback)
        } catch AppError.insufficientRole {
            throw AppError.notYourBooking
        }
    }
}
