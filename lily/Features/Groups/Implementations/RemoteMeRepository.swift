import Foundation

final class RemoteMeRepository: MeRepository {
    private let client: any APIClient

    init(client: any APIClient) {
        self.client = client
    }

    func me() async throws -> Account {
        try await client.send(.get(AppConfig.API.Paths.me), failingWith: .unknown)
    }

    func deletionPlan() async throws -> DeletionPlan {
        try await client.send(.get(AppConfig.API.Paths.meDeletionPlan), failingWith: .deletionPlanUnavailable)
    }

    /// `202 Accepted` with an empty body, replays included. The one 401 that is an answer is the caller gate's,
    /// which names itself in a body; the security chain's and the client's own for a token that cannot be had
    /// carry none and stay the failure every other route reads.
    func deleteAccount() async throws -> DeletionClaim {
        do {
            _ = try await client.send(APIRequest<NoContent>.delete(AppConfig.API.Paths.me))
            return .claimed
        } catch let error as APIError where error.saysTheAccountIsDeleted {
            return .alreadyDeleted
        } catch let error as APIError {
            throw error.appError(fallback: .accountDeletionFailed)
        } catch let error as URLError where error.code != .cancelled {
            throw AppError.network
        }
    }
}
