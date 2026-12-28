import Foundation

/// The answer of `GET /api/me/deletion-plan`: what deleting the account would touch, as seven advisory counts for the
/// summary copy (one localized plural line per non-zero count). The execute path re-derives everything per entity, so
/// the preview can be stale by confirm time and the copy frames it as approximate.
nonisolated struct DeletionPlan: Hashable, Codable, Sendable {
    /// Owned groups that would pass to their longest-standing member.
    let groupsTransferring: Int
    /// Owned groups with no eligible member to take them, deleted outright.
    let groupsDeleted: Int
    /// Upcoming games the caller hosts, removed with the players notified.
    let eventsCancelled: Int
    /// Entries in tournaments still taking registrations, withdrawn.
    let entriesWithdrawn: Int
    /// Upcoming tournaments the caller organizes, cancelled.
    let tournamentsCancelled: Int
    /// Coaching requests and sessions still ahead, as the coach and as the one who booked, declined or cancelled
    /// with the other person told. A backend older than the coaches sends no such key: none.
    var bookingsCancelled = 0
    /// Packs of sessions, asked for or sold, that still wait for an answer or hold a session: taken back, declined
    /// or closed. A backend older than the count sends no such key: none.
    var packsClosed = 0
}

nonisolated extension DeletionPlan {
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        groupsTransferring = try container.decode(Int.self, forKey: .groupsTransferring)
        groupsDeleted = try container.decode(Int.self, forKey: .groupsDeleted)
        eventsCancelled = try container.decode(Int.self, forKey: .eventsCancelled)
        entriesWithdrawn = try container.decode(Int.self, forKey: .entriesWithdrawn)
        tournamentsCancelled = try container.decode(Int.self, forKey: .tournamentsCancelled)
        bookingsCancelled = try container.decodeIfPresent(Int.self, forKey: .bookingsCancelled) ?? 0
        packsClosed = try container.decodeIfPresent(Int.self, forKey: .packsClosed) ?? 0
    }
}

/// What the backend said to `DELETE /api/me`.
nonisolated enum DeletionClaim: Equatable, Sendable {
    /// `202`: the deletion job is claimed, for the first call and for a replay into a running job alike.
    case claimed
    /// The caller gate refused the caller as an account that is deleted already: the job of an earlier request
    /// has completed.
    case alreadyDeleted
}

/// How the delete flow reads a failure (the deletion contract).
nonisolated enum DeletionSettle {
    /// The inverted success check of the account read, valid once the backend claimed the job: the claim itself
    /// ends the account's sessions at the pool, so a 401 (`.sessionExpired`, with or without the gate's body) or
    /// `USER_NOT_FOUND` means the deletion landed, never a failure.
    static func isLanded(_ error: AppError) -> Bool {
        error == .sessionExpired || error == .userNotFound
    }

    /// A failure of the delete request that says nothing of whether the job was claimed: the backend claims
    /// before it answers, so a lost connection or the route's fallback (a 5xx) is settled by asking again, which
    /// replays into the same job.
    static func leavesClaimUnknown(_ error: AppError) -> Bool {
        error == .network || error == .accountDeletionFailed
    }
}
