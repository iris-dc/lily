import Foundation

/// What a group offers the caller, decided in one place from the group and the caller's id so the screens and their
/// tests agree. The analogue of `Participation`. The server stays the authority: a stale role only changes which
/// buttons show, every call is re-checked there. A direct conversation is its own case: chat and the two-person
/// roster, nothing a group offers beyond that (the backend refuses those too). A member of a tournament's or an event's room, or
/// of a room of a kind this build does not know (a newer backend's), gets the same: a tournament is entered and left
/// through its entries, an event through its participation, and an unknown kind's rules are the backend's, not this
/// build's to guess. A group chat keeps the owner and member rungs with a chat's own powers: no admins, bans, invites
/// or games, every member adds people.
nonisolated enum GroupAccess: Equatable, Sendable {
    /// Guests see the group; joining needs an account.
    case guest
    case canJoin
    /// A private group the caller is not in; entered only by accepting an invite from the inbox.
    case inviteOnly
    case member(MemberRole)
    /// No seats left and the caller is not in.
    case full
    /// The caller's side of a direct conversation.
    case conversation
    /// A member of a tournament's or an event's room, or of a room of a kind this build does not know: chat and the
    /// roster, nothing a group offers beyond that.
    case room
    /// A member of a group chat: the owner renames it, removes people and deletes it, a member leaves, both add people.
    case groupChat(MemberRole)

    init(group: SportGroup, userID: String?) {
        guard userID != nil else {
            self = .guest
            return
        }
        if group.isDirect, group.isMember {
            self = .conversation
        } else if group.isTournamentRoom || group.isEventRoom || group.kind.isUnknown, group.isMember {
            self = .room
        } else if group.isGroupChat, let role = group.role {
            self = .groupChat(role)
        } else if let role = group.role {
            self = .member(role)
        } else if group.isFull {
            self = .full
        } else if group.isPublic {
            self = .canJoin
        } else {
            self = .inviteOnly
        }
    }

    private var role: MemberRole? {
        switch self {
        case .member(let role), .groupChat(let role): role
        case .guest, .canJoin, .inviteOnly, .full, .conversation, .room: nil
        }
    }

    private var isGroupChat: Bool {
        if case .groupChat = self { return true }
        return false
    }

    var isMember: Bool {
        switch self {
        case .member, .conversation, .room, .groupChat: true
        case .guest, .canJoin, .inviteOnly, .full: false
        }
    }
    var canChat: Bool { isMember }
    /// Owners cannot leave; nobody leaves a conversation or a room through the group routes (a tournament's is left
    /// through its entry, an event's through its participation, an unknown kind's rule is the backend's).
    var canLeave: Bool { role.map { $0 != .owner } ?? false }
    var canEdit: Bool { role?.isAdmin ?? false }
    var canDelete: Bool { role == .owner }
    /// A group chat has its owner and members, nothing between.
    var canChangeRoles: Bool { role == .owner && !isGroupChat }
    /// Every member of a group chat puts people in, up to its size; a group invites instead (`canInvite(in:)`).
    var canAddPeople: Bool { isGroupChat }

    /// Members see the roster of any group; a public group's is open to every signed-in caller, a private group's
    /// stays members-only. Guests see none: the backend answers the roster route with a token only.
    func canSeeMembers(in group: SportGroup) -> Bool {
        isMember || (self != .guest && group.isPublic)
    }

    /// Whoever may read the group may report it, as Laurel's `requireReadable` admits (members of any group, every
    /// signed-in caller of a public one, guests never), except the owner, like a tournament's organiser. `.conversation`
    /// and `.room` never reach a group detail, so they need no rule of their own.
    func canReport(in group: SportGroup) -> Bool {
        canSeeMembers(in: group) && role != .owner
    }

    /// Owners and admins always; members when the group allows it; nobody in a group chat, which hosts nothing.
    func canCreateEvents(in group: SportGroup) -> Bool {
        !isGroupChat && allows(group.membersCanCreateEvents)
    }

    /// As above; a group chat takes no invites, its people are added (`canAddPeople`).
    func canInvite(in group: SportGroup) -> Bool {
        !isGroupChat && allows(group.membersCanInvite)
    }

    /// The invites nobody answered yet are the owner's and the admins' to list and withdraw, the roles that manage
    /// the roster and the bans; a group chat takes no invites, and a conversation or a room has no roles.
    var canManageInvites: Bool {
        guard case .member(let role) = self else { return false }
        return role.isAdmin
    }

    /// Admins act on members; owners on members and admins; nobody on the owner.
    func canRemove(_ other: MemberRole) -> Bool {
        switch role {
        case .owner: other == .member || other == .admin
        case .admin: other == .member
        default: false
        }
    }

    /// Whoever may remove may ban, except in a group chat, which keeps no bans.
    func canBan(_ other: MemberRole) -> Bool {
        !isGroupChat && canRemove(other)
    }

    /// Polls go into a group, a group chat or a tournament's or an event's room the caller is in, never a
    /// conversation, nor a room of a kind this build does not know.
    func canCreatePolls(in group: SportGroup) -> Bool {
        isMember && !group.isDirect && !group.kind.isUnknown
    }

    /// Either side of a conversation; in a group, a group chat or a tournament's or an event's room, its admins and
    /// owner; never in a room of a kind this build does not know, whose rules are the backend's.
    func canPin(in group: SportGroup) -> Bool {
        self == .conversation || (isMember && group.role?.isAdmin == true && !group.kind.isUnknown)
    }

    private func allows(_ membersMay: Bool) -> Bool {
        guard let role else { return false }
        return role.isAdmin || membersMay
    }
}
