import Foundation

/// The caller's own account as the backend sees it: operator status, where live chat connects, and the account's own
/// deletion.
protocol MeRepository {
    func me() async throws -> Account
    /// The advisory preview of what deleting the account touches; the backend re-derives everything on execute.
    func deletionPlan() async throws -> DeletionPlan
    /// Asks the backend to delete the account. Asynchronous-accepted: `.claimed` means the deletion job is
    /// claimed, first call and replays alike; `.alreadyDeleted` is the caller gate's own word that the job has
    /// completed. A 401 that carries no such word throws `.sessionExpired`: the session is over, and nothing is
    /// known of the account.
    @discardableResult
    func deleteAccount() async throws -> DeletionClaim
}
