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

    func approve(id: String) async throws -> Booking {
        try await send(.post(AppConfig.API.Paths.bookingApprove(id: id)), failingWith: .bookingActionFailed)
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

    /// The shared mapping reads `FORBIDDEN` as a group role's refusal; on a booking route it is the other side's
    /// action (only the coach answers, only the booker reviews).
    private func send<Response: Decodable>(_ request: APIRequest<Response>,
                                           failingWith fallback: AppError) async throws -> Response {
        do {
            return try await client.send(request, failingWith: fallback)
        } catch AppError.insufficientRole {
            throw AppError.notYourBooking
        }
    }
}
