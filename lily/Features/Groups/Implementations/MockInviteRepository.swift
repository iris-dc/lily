import Foundation

#if DEBUG
/// Direct invites without a backend: the candidates are the people on the rosters of the caller's other mock groups
/// and tournament rooms and the people in the caller's games, minus the target group's own roster
/// (`MockInviteCandidatePool`). Sent invites are remembered per group for the run (`MockInviteLedger`), so `isInvited`
/// follows and a repeat answers the same invite. Nothing lands in an inbox: the mock user's inbox is the only one
/// there is. The invites sent in the run are the group's pending ones, which its owner and admins list and
/// withdraw, with the backend's refusals.
final class MockInviteRepository: InviteRepository, PendingInviteRepository {
    private let ledger = MockInviteLedger()
    private let pool: MockInviteCandidatePool
    private let groups: MockGroupRepository
    private let identity: any IdentityProvider
    private let logger: any Logging
    private let now: () -> Date

    init(groups: MockGroupRepository,
         events: MockEventRepository? = nil,
         identity: any IdentityProvider,
         logger: any Logging,
         now: @escaping () -> Date = { .now }) {
        self.groups = groups
        self.identity = identity
        self.logger = logger
        self.now = now
        pool = MockInviteCandidatePool(groups: groups, events: events, now: now)
    }

    func candidates(groupID: String) async throws -> [InviteCandidate] {
        try await requireInviteRights(in: groupID)
        let candidates = try await self.candidates(in: groupID)
        logger.debug(.groups, "Mock invite candidates served for group \(groupID) (\(candidates.count))")
        return candidates
    }

    /// The backend's refusals in its order: nobody invites themselves (its `400` before any read, which the app
    /// reads as the route's fallback), the group and the caller's rights, whether the caller can reach the
    /// target at all (somebody they share nothing with is answered like an account that is gone, a banned person
    /// they know from nowhere else included), then the target's row in the group; a pending invite is replayed.
    func invite(groupID: String, userID: String) async throws -> SentInvite {
        guard userID != identity.currentUserID else { throw AppError.inviteUnavailable }
        try await requireInviteRights(in: groupID)
        guard try await pool.knows(userID) else { throw AppError.overtaken(.personOutOfReach) }
        if let row = groups.roster(of: groupID).first(where: { $0.userId == userID }) {
            throw row.role == .banned ? AppError.cannotInvite : AppError.alreadyMember
        }
        guard let candidate = try await candidates(in: groupID).first(where: { $0.userId == userID }) else {
            throw AppError.overtaken(.personOutOfReach)
        }
        return ledger.send(to: candidate, into: .group(id: groupID), now: now(), logger: logger)
    }

    /// The pool minus the group's roster and the caller, for a caller whose rights were checked.
    private func candidates(in groupID: String) async throws -> [InviteCandidate] {
        var seen = Set(groups.roster(of: groupID).map(\.userId))
        if let callerID = identity.currentUserID { seen.insert(callerID) }
        return try await pool.candidates(excludingGroup: groupID, seen: &seen) { ledger.isInvited($0, into: groupID) }
    }

    /// The run's invites into the group, all sent by the caller, newest first.
    func pendingInvites(groupID: String) async throws -> [PendingInvite]? {
        try await requireInviteManagement(in: groupID)
        let caller = identity.currentUserID ?? ""
        let pending = ledger.pending(into: groupID, now: now()).map { invite in
            PendingInvite(id: invite.id,
                          groupId: groupID,
                          inviteeUserId: invite.inviteeUserId,
                          inviteeName: invite.inviteeName,
                          inviterUserId: caller,
                          inviterName: AppBranding.Groups.Create.mockOwnerName,
                          createdAt: invite.createdAt,
                          expiresAt: invite.expiresAt)
        }
        logger.debug(.groups, "Mock pending invites served for group \(groupID) (\(pending.count))")
        return pending
    }

    /// Like the backend: nothing pending for the person is no failure.
    func withdrawInvite(groupID: String, userID: String) async throws {
        try await requireInviteManagement(in: groupID)
        let wasPending = ledger.withdraw(userID, from: groupID)
        logger.info(.groups, "Mock invite into group \(groupID) withdrawn for \(userID) (pending: \(wasPending))")
    }

    /// Like the backend: the owner and the admins of a group they can see; a member below them, and anyone in a
    /// conversation, a room or a group chat, is `FORBIDDEN`; an outsider is told what the group's reads tell them.
    private func requireInviteManagement(in groupID: String) async throws {
        guard identity.currentUserID != nil else { throw AppError.sessionExpired }
        let group = try await groups.group(id: groupID)
        let access = GroupAccess(group: group, userID: identity.currentUserID)
        guard access.isMember else { throw AppError.notAMember }
        guard access.canManageInvites else { throw AppError.insufficientRole }
    }

    /// Like the backend: a signed-in member with invite rights, in a group they can see.
    private func requireInviteRights(in groupID: String) async throws {
        guard identity.currentUserID != nil else { throw AppError.sessionExpired }
        let group = try await groups.group(id: groupID)
        let access = GroupAccess(group: group, userID: identity.currentUserID)
        guard access.canChat else { throw AppError.notAMember }
        guard access.canInvite(in: group) else { throw AppError.insufficientRole }
    }
}
#endif
