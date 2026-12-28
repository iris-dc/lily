import Foundation

/// Direct invites from the Laurel backend (inbox plan, section 2.2). Every route falls back to `.inviteUnavailable`;
/// the codes with copy of their own (`ALREADY_MEMBER`, `CANNOT_INVITE`, ...) map through the shared
/// `BackendErrorCode`. `USER_NOT_FOUND` on the send is restated: the backend answers it for an account that is gone
/// and for somebody the caller shares nothing with any more alike.
final class RemoteInviteRepository: InviteRepository, PendingInviteRepository {
    private let client: any APIClient

    init(client: any APIClient) {
        self.client = client
    }

    /// The candidates come as `{items: [InviteCandidate]}` without a cursor.
    func candidates(groupID: String) async throws -> [InviteCandidate] {
        let request = APIRequest<Page<InviteCandidate>>.get(AppConfig.API.Paths.groupInvitees(id: groupID))
        return try await client.send(request, failingWith: .inviteUnavailable).items
    }

    func invite(groupID: String, userID: String) async throws -> SentInvite {
        let request = APIRequest<SentInvite>.post(AppConfig.API.Paths.groupInvites(id: groupID),
                                                  body: SendInvitePayload(userId: userID))
        do {
            return try await client.send(request, failingWith: .inviteUnavailable)
        } catch let error as AppError {
            throw error.asInviteRefusal
        }
    }

    /// The list comes as `{items: [PendingInvite]}` without a cursor. A backend from before the route has the
    /// path for the send alone and answers the read `405`, read as "not served" like a bare 404.
    func pendingInvites(groupID: String) async throws -> [PendingInvite]? {
        let request = APIRequest<Page<PendingInvite>>.get(AppConfig.API.Paths.groupInvites(id: groupID))
        return try await client.sendIfServed(request, failingWith: .inviteUnavailable)?.items
    }

    func withdrawInvite(groupID: String, userID: String) async throws {
        let request = APIRequest<NoContent>.delete(AppConfig.API.Paths.groupInvite(id: groupID, userID: userID))
        _ = try await client.send(request, failingWith: .inviteUnavailable)
    }
}

nonisolated extension AppError {
    /// On a route that names another person to invite or to add, `USER_NOT_FOUND` says the caller cannot reach
    /// them, whatever the reason; every other error is itself. The event, tournament and group chat routes and
    /// the mocks answer through it too.
    var asInviteRefusal: AppError {
        self == .userNotFound ? .overtaken(.personOutOfReach) : self
    }
}
