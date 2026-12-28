import Foundation

/// Session packs from the Laurel backend. Failures arrive as `AppError`, ready for the popup. A request that
/// fails without a code of its own reads as a booking request's does, and a list as the bookings' own, since the
/// packs stand among the sessions; the four writes have a fallback of their own. A backend that has no packs
/// yet holds none: its list is empty, never a failure.
final class RemotePackRepository: PackRepository {
    private let client: any APIClient
    private let logger: any Logging

    init(client: any APIClient, logger: any Logging) {
        self.client = client
        self.logger = logger
    }

    func request(_ request: PackRequest) async throws -> SessionPack {
        let call = APIRequest<SessionPack>.post(AppConfig.API.Paths.coachPacks(coachID: request.coachID),
                                                body: PackRequestPayload(request: request))
        return try await send(call, failingWith: .bookingRequestFailed)
    }

    /// The list comes as `{packs: [Pack]}` without a cursor: the one list of the coaches' routes under a key of
    /// its own, where the others answer `{items: [...]}` (hence `PacksResponse` beside `Page`). A backend that does
    /// not serve the path has no packs for anyone: an empty list, so every screen that reads packs stands as it
    /// does without them.
    func packs(as role: BookingRole) async throws -> [SessionPack] {
        let query = [URLQueryItem(name: AppConfig.API.Query.role, value: role.wireName)]
        let list = APIRequest<PacksResponse>.get(AppConfig.API.Paths.myPacks, query: query)
        let answer = try await asPackRoute { [client] in try await client.sendIfServed(list, failingWith: .bookingsUnavailable) }
        guard let answer else {
            logger.warning(.network, "The backend serves no \(AppConfig.API.Paths.myPacks): no packs as the \(role.wireName)")
            return []
        }
        return answer.packs
    }

    func pack(coachID: String, id: String) async throws -> SessionPack {
        try await send(.get(AppConfig.API.Paths.coachPack(coachID: coachID, id: id)), failingWith: .bookingsUnavailable)
    }

    func approve(coachID: String, id: String) async throws -> SessionPack {
        try await send(.post(AppConfig.API.Paths.coachPackApprove(coachID: coachID, id: id)), failingWith: .packActionFailed)
    }

    func decline(coachID: String, id: String) async throws -> SessionPack {
        try await send(.post(AppConfig.API.Paths.coachPackDecline(coachID: coachID, id: id)), failingWith: .packActionFailed)
    }

    func cancel(coachID: String, id: String) async throws -> SessionPack {
        try await send(.post(AppConfig.API.Paths.coachPackCancel(coachID: coachID, id: id)), failingWith: .packActionFailed)
    }

    func close(coachID: String, id: String) async throws -> SessionPack {
        try await send(.post(AppConfig.API.Paths.coachPackClose(coachID: coachID, id: id)), failingWith: .packActionFailed)
    }

    private func send<Response: Decodable>(_ request: APIRequest<Response>,
                                           failingWith fallback: AppError) async throws -> Response {
        try await asPackRoute { [client] in try await client.send(request, failingWith: fallback) }
    }

    /// The shared mapping reads `FORBIDDEN` as a group role's refusal; on a pack route it is the other side's
    /// write (only the coach answers a request, only the person who asked withdraws it), which has words of
    /// its own: the caller is a party to the pack.
    private func asPackRoute<Answer>(_ call: () async throws -> Answer) async throws -> Answer {
        do {
            return try await call()
        } catch AppError.insufficientRole {
            throw AppError.notYourPack
        }
    }
}

/// The answer of `GET /api/me/packs`: the caller's packs on the side asked for.
nonisolated struct PacksResponse: Decodable, Equatable, Sendable {
    let packs: [SessionPack]
}
