import Foundation

#if DEBUG
/// Fixture groups with in-memory memberships and rosters, for previews, UI tests and `-mock-events` runs. The caller
/// is whoever `identity` names at the moment of the call; the fixture memberships are theirs.
final class MockGroupRepository: GroupRepository {
    /// Stored state is internal, not private, so the `+Direct`, `+Discover` and `+Tournaments` siblings can reach it.
    var groups: [SportGroup]
    /// The other members of each group, banned rows included; the caller's own row comes from the group's membership.
    var rosters: [String: [GroupMember]]
    /// Conversations the caller cleared (`MockChatRepository.clearHistory`): out of Mine until a new line arrives.
    var hiddenConversationIDs: Set<String> = []
    /// Whom the caller blocked (the moderation mock's list): the conversation with them is out of Mine, as on the
    /// backend.
    var blockedUsers: () -> Set<String> = { [] }
    /// When the game behind an event's room starts, by room id, for the rooms the event mock registered: the
    /// backend lists a game's room among the caller's only until the game is `mineGameRoomsWindow` over.
    var gameStarts: [String: Date] = [:]
    /// The rooms of begun games whose roster still names the caller while they hold no row there: such a room
    /// counts one member fewer than its game has players.
    var roomsLeftOnRoster: Set<String> = []
    /// The mock world's bucket, where the caller's own photo is read for their row in a roster.
    var photos = MockPhotoStore()
    /// The draft behind each group made here, by client id: Laurel compares a repeated create with what it stored and
    /// refuses other details under the same id.
    private var drafts: [String: GroupDraft] = [:]
    /// Told, each in turn, the id of a private group the caller just left: the event mock takes them out of its
    /// games and the tournament mock out of its tournaments, as the backend's departure pass does.
    var onPrivateDeparture: [(String) -> Void] = []
    let identity: any IdentityProvider
    let logger: any Logging
    let now: () -> Date

    init(identity: any IdentityProvider, logger: any Logging, now: @escaping () -> Date = { .now }) {
        let created = now()
        self.groups = MockGroupFixtures.make(now: created)
        self.rosters = Dictionary(uniqueKeysWithValues: groups.map { group in
            (group.id, MockGroupFixtures.roster(for: group.id, now: created))
        })
        self.identity = identity
        self.logger = logger
        self.now = now
    }

    func groups(in scope: GroupScope, cursor: String?, near position: Coordinate?) async throws -> Page<SportGroup> {
        logger.debug(.groups, "Mock groups served for \(scope == .mine ? "mine" : "discover")")
        switch scope {
        case .mine:
            let blocked = blockedUsers()
            let mine = groups.filter {
                !$0.isDeleted && $0.isMember && !hiddenConversationIDs.contains($0.id) && isListedInMine($0)
                    && !($0.counterpart.map { blocked.contains($0.userId) } ?? false)
            }
            return Page(items: mine.sorted(by: SportGroup.mineOrder))
        case .discover(_, let type):
            return discover(prefix: scope.searchPrefix, type: type, near: position)
        }
    }

    func group(id: String) async throws -> SportGroup {
        try readable(id)
    }

    /// Like the backend: the draft's client id is the group id, so a repeated create answers the same group, the same id
    /// with other details is `GROUP_ID_REUSED`, and the id of a deleted group is `GROUP_ID_TAKEN` (the tombstone keeps
    /// it; nothing replays it).
    func create(_ draft: GroupDraft) async throws -> SportGroup {
        if let existing = groups.first(where: { $0.id == draft.clientId }) {
            guard !existing.isDeleted else { throw AppError.groupCreationFailed }
            guard drafts[draft.clientId] == draft else { throw AppError.createIdReused }
            logger.info(.groups, "Mock create replayed for group \(existing.id)")
            return existing
        }
        let group = draft.makeGroup(ownerName: AppBranding.Groups.Create.mockOwnerName, now: now())
        groups.append(group)
        rosters[group.id] = []
        drafts[group.id] = draft
        logger.info(.groups, "Group created \(group.id) (\(group.visibility.rawValue))")
        return group
    }

    func update(id: String, _ draft: GroupDraft) async throws -> SportGroup {
        let group = try readable(id)
        guard group.role?.isAdmin == true else { throw AppError.insufficientRole }
        try requireGroupRoute(group)
        drafts[id] = draft
        return store(group.updating(with: draft))
    }

    func delete(id: String) async throws -> SportGroup {
        let group = try readable(id)
        guard group.role == .owner else { throw AppError.insufficientRole }
        try requireGroupOrChatRoute(group)
        return store(group.markingDeleted(at: now()))
    }

    func join(id: String) async throws -> SportGroup {
        let group = try readable(id)
        // Like the backend, a member joining again is answered before the group's rules are consulted; a group chat's
        // member is told the chat takes no joins.
        if group.isMember {
            guard !group.isGroupChat else { throw AppError.insufficientRole }
            return group
        }
        guard group.isPublic else { throw AppError.groupNotFound }
        try requireGroupRoute(group)
        return try admit(group, via: "public")
    }

    /// The way in for an accepted invite (`MockInboxRepository`): private groups too.
    func admit(id: String) throws -> SportGroup {
        guard let group = find(id) else { throw AppError.groupNotFound }
        return try admit(group, via: "invite")
    }

    func leave(id: String) async throws -> SportGroup {
        let group = try readable(id)
        guard let role = group.role else { throw AppError.notAMember }
        try requireGroupOrChatRoute(group)
        guard role != .owner else { throw AppError.ownerCannotLeave }
        logger.info(.groups, "Left group \(id)")
        let left = store(group.dropping())
        if group.isCommunity, !group.isPublic { onPrivateDeparture.forEach { $0(id) } }
        return left
    }

    func remove(id: String, userID: String) async throws -> SportGroup {
        if userID == identity.currentUserID { return try await leave(id: id) }
        let group = try readable(id)
        let target = try other(userID, in: group)
        let access = GroupAccess(group: group, userID: identity.currentUserID)
        // A banned row is the bans route's to lift: whoever may remove at all is told so, as the backend tells them.
        if target.role == .banned, access.canRemove(.member) { throw AppError.memberBanned }
        guard access.canRemove(target.role) else { throw AppError.insufficientRole }
        rosters[id]?.removeAll { $0.userId == userID }
        return store(group.dropping(group.membership))
    }

    func setRole(id: String, userID: String, _ role: MemberRole) async throws -> GroupMember {
        let group = try readable(id)
        let target = try other(userID, in: group)
        let access = GroupAccess(group: group, userID: identity.currentUserID)
        // A ban of somebody banned already changes nothing and answers the row, as the backend does.
        if role == .banned, target.role == .banned, access.canBan(.member) { return target }
        guard role == .banned ? access.canBan(target.role) : access.canChangeRoles else { throw AppError.insufficientRole }
        if role == .banned, target.role != .banned {
            store(group.dropping(group.membership))
        }
        return replace(target.withRole(role), in: id)
    }

    /// Members see their own row too; a public group's roster answers any signed-in caller (a guest gets the 401), a
    /// private group's is not there for outsiders (`readable`).
    func members(id: String) async throws -> [GroupMember] {
        guard let callerID = identity.currentUserID else { throw AppError.sessionExpired }
        let group = try readable(id)
        // Every row's photo is the account's as it stands now, whatever the roster was seeded with.
        let others = roster(of: id).filter { $0.role != .banned }.map { row in
            var row = row
            row.avatar = photos.avatar(of: row.userId, caller: callerID)
            return row
        }
        guard let role = group.role, let membership = group.membership else { return others.sorted(by: Self.rosterOrder) }
        let me = GroupMember(userId: callerID,
                             displayName: AppBranding.Groups.Create.mockOwnerName,
                             role: role,
                             joinedAt: membership.joinedAt,
                             avatar: photos.avatar(of: callerID, caller: callerID))
        return (others + [me]).sorted(by: Self.rosterOrder)
    }

    func bans(id: String) async throws -> [GroupMember] {
        let group = try readable(id)
        guard group.role?.isAdmin == true else { throw AppError.insufficientRole }
        try requireGroupRoute(group)
        return roster(of: id).filter { $0.role == .banned }
    }

    func unban(id: String, userID: String) async throws {
        let group = try readable(id)
        guard group.role?.isAdmin == true else { throw AppError.insufficientRole }
        try requireGroupRoute(group)
        rosters[id]?.removeAll { $0.userId == userID && $0.role == .banned }
    }

    private func admit(_ group: SportGroup, via: String) throws -> SportGroup {
        if group.isMember { return group }
        guard !group.isFull else { throw AppError.groupFull }
        logger.info(.groups, "Joined group \(group.id) (\(via))")
        return store(group.updatingMembership(membershipOnJoin(of: group), memberCount: group.memberCount + 1))
    }

    /// The row of someone joining now: a member, read up to the room's latest message.
    func membershipOnJoin(of group: SportGroup) -> GroupMembership {
        GroupMembership(role: .member, joinedAt: now(), lastReadMessageId: group.lastMessageId)
    }

    /// The group as a reader may see it: a private group is not there for anyone who is not in it.
    private func readable(_ id: String) throws -> SportGroup {
        guard let group = find(id), group.isPublic || group.isMember else { throw AppError.groupNotFound }
        return group
    }

    /// The backend's `requireGroupKind`: a conversation, a tournament's room and an event's room are entered and left
    /// through the person, the tournament or the event, and a group chat has its own routes, so the group routes
    /// answer FORBIDDEN; an unknown kind passes, as there.
    private func requireGroupRoute(_ group: SportGroup) throws {
        try requireGroupOrChatRoute(group)
        guard !group.isGroupChat else { throw AppError.insufficientRole }
    }

    /// The routes a group chat shares with a group: leaving and deleting here, removing a member through `GroupAccess`.
    private func requireGroupOrChatRoute(_ group: SportGroup) throws {
        guard !group.isDirect, !group.isTournamentRoom, !group.isEventRoom else { throw AppError.insufficientRole }
    }

    func find(_ id: String) -> SportGroup? {
        groups.first { $0.id == id && !$0.isDeleted }
    }

    /// The other members of a group with its banned rows, live: the invite mock sifts them the way the backend does.
    func roster(of groupID: String) -> [GroupMember] {
        rosters[groupID] ?? []
    }

    private func other(_ userID: String, in group: SportGroup) throws -> GroupMember {
        guard let member = roster(of: group.id).first(where: { $0.userId == userID }) else { throw AppError.notAMember }
        return member
    }

    /// The one replace of a stored group; the `+Tournaments` extension writes its rooms through it too.
    @discardableResult
    func store(_ group: SportGroup) -> SportGroup {
        if let index = groups.firstIndex(where: { $0.id == group.id }) {
            groups[index] = group
        }
        return group
    }

    private func replace(_ member: GroupMember, in groupID: String) -> GroupMember {
        if let index = rosters[groupID]?.firstIndex(where: { $0.userId == member.userId }) {
            rosters[groupID]?[index] = member
        }
        return member
    }

    /// Owner first, then admins, then by join time, as the backend orders a roster.
    private static func rosterOrder(_ lhs: GroupMember, _ rhs: GroupMember) -> Bool {
        let rank: (MemberRole) -> Int = { $0 == .owner ? 0 : $0 == .admin ? 1 : 2 }
        return rank(lhs.role) != rank(rhs.role) ? rank(lhs.role) < rank(rhs.role) : lhs.joinedAt < rhs.joinedAt
    }
}

/// The chat's bookkeeping on a room: the caller's read marker and the room's last message.
extension MockGroupRepository {
    /// The caller's read marker, monotonic like the backend's, and the membership's `hasUnread` recomputed from it,
    /// so a Mine reload shows a room read here as read. Answers where the marker stands.
    func markRead(id: String, messageID: String) throws -> String {
        let group = try readable(id)
        guard let membership = group.membership else { throw AppError.notAMember }
        let marker = max(membership.lastReadMessageId ?? "", messageID)
        let read = GroupMembership(role: membership.role,
                                   joinedAt: membership.joinedAt,
                                   lastReadMessageId: marker,
                                   hasUnread: (group.lastMessageId ?? "") > marker)
        store(group.updatingMembership(read, memberCount: group.memberCount))
        return marker
    }

    /// A new line in the room: the group's last message moves to it, as the backend's bookkeeping does after a
    /// send, and the room reads unread for the caller until their marker reaches it. The backend judges that by
    /// the two ids alone, whoever sent the line. Where a sender's own send moves their marker, the send does it
    /// (`MockChatRepository.send`), not this bookkeeping.
    func noteMessage(_ message: ChatMessage, in groupID: String) {
        guard let moved = find(groupID)?.noting(message) else { return }
        guard let membership = moved.membership else {
            _ = store(moved)
            return
        }
        let unread = (moved.lastMessageId ?? "") > (membership.lastReadMessageId ?? "")
        let judged = GroupMembership(role: membership.role,
                                     joinedAt: membership.joinedAt,
                                     lastReadMessageId: membership.lastReadMessageId,
                                     hasUnread: unread)
        _ = store(moved.updatingMembership(judged, memberCount: moved.memberCount))
    }
}
#endif
