import Foundation
@testable import lily

extension SportGroup {
    /// A public group the caller is not in; every optional detail absent unless given, so tests state only what they test.
    static func fixture(id: String = "g",
                        name: String = "Group",
                        visibility: GroupVisibility = .public,
                        type: EventType? = nil,
                        memberCount: Int = 5,
                        maxMembers: Int = AppConfig.Groups.maxMembers,
                        channelEpoch: Int = 1,
                        membersCanCreateEvents: Bool = true,
                        membersCanInvite: Bool = true,
                        lastMessageId: String? = nil,
                        lastMessageAt: Date? = nil,
                        createdAt: Date = Date(timeIntervalSince1970: 1_700_000_000),
                        deletedAt: Date? = nil,
                        role: MemberRole? = nil,
                        lastReadMessageId: String? = nil,
                        hasUnread: Bool = false,
                        kind: GroupKind = .group,
                        location: EventLocation? = nil) -> SportGroup {
        SportGroup(id: id,
                   name: name,
                   visibility: visibility,
                   type: type,
                   ownerName: "Owner",
                   memberCount: memberCount,
                   maxMembers: maxMembers,
                   channelEpoch: channelEpoch,
                   membersCanCreateEvents: membersCanCreateEvents,
                   membersCanInvite: membersCanInvite,
                   lastMessageId: lastMessageId,
                   lastMessageAt: lastMessageAt,
                   createdAt: createdAt,
                   deletedAt: deletedAt,
                   membership: role.map {
                       GroupMembership(role: $0, joinedAt: createdAt, lastReadMessageId: lastReadMessageId, hasUnread: hasUnread)
                   },
                   kind: kind,
                   location: location)
    }

    /// An event's room as the backend shapes one: kind `event`, no group powers; `role` is the caller's row.
    static func eventRoomFixture(id: String = "e",
                                 name: String = "Sunset 5-a-side",
                                 visibility: GroupVisibility = .public,
                                 memberCount: Int = 6,
                                 role: MemberRole? = .member,
                                 lastMessageAt: Date? = nil) -> SportGroup {
        fixture(id: id,
                name: name,
                visibility: visibility,
                type: .football,
                memberCount: memberCount,
                maxMembers: 11,
                membersCanCreateEvents: false,
                membersCanInvite: false,
                lastMessageAt: lastMessageAt,
                role: role,
                kind: .event)
    }
}

extension GroupDraft {
    /// A public draft that passes validation: a name and a place at the demo centre; `coordinate: nil` exercises the
    /// missing-spot path. The spot counts as picked on the map, satisfying the round-5 choice rule like a user's
    /// own pick.
    static func fixture(clientId: String = "3f2504e0-4f89-11d3-9a0c-0305e82c3302",
                        coordinate: Coordinate? = AppConfig.Location.mockCenter) -> GroupDraft {
        var draft = GroupDraft(clientId: clientId)
        draft.name = "Kreuzberg Kickers"
        draft.locationName = "Görlitzer Park"
        draft.coordinate = coordinate
        draft.spotPickedOnMap = true
        return draft
    }
}

extension GroupMember {
    static func fixture(userId: String = "u-2", role: MemberRole = .member) -> GroupMember {
        GroupMember(userId: userId,
                    displayName: "Member \(userId)",
                    role: role,
                    joinedAt: Date(timeIntervalSince1970: 1_700_000_000))
    }
}

extension InviteCandidate {
    /// Someone the caller shares Kreuzberg Kickers with, not yet invited.
    static func fixture(userId: String = "u-2",
                        displayName: String = "Marta",
                        via: InviteCandidateSource = .group,
                        viaName: String = "Kreuzberg Kickers",
                        isInvited: Bool = false) -> InviteCandidate {
        InviteCandidate(userId: userId, displayName: displayName, via: via, viaName: viaName, isInvited: isInvited)
    }
}

extension SentInvite {
    /// A pending invite as the backend answers a send, a week before it expires; into a group unless a tournament or
    /// an event is named.
    static func fixture(id: String = "01J9INVITE0000000000000001",
                        groupID: String? = "g",
                        tournamentID: String? = nil,
                        eventID: String? = nil,
                        inviteeUserId: String = "u-2",
                        inviteeName: String = "Marta",
                        createdAt: Date = Date(timeIntervalSince1970: 1_800_000_000)) -> SentInvite {
        SentInvite(id: id,
                   groupId: groupID,
                   tournamentId: tournamentID,
                   eventId: eventID,
                   inviteeUserId: inviteeUserId,
                   inviteeName: inviteeName,
                   status: .pending,
                   createdAt: createdAt,
                   expiresAt: createdAt.addingTimeInterval(7 * 86_400))
    }
}

extension Account {
    static func fixture(termsVersion: Int = 1,
                        acceptedTermsVersion: Int? = 1,
                        isOperator: Bool = false,
                        realtimeEndpoint: URL? = nil,
                        attachmentsEnabled: Bool = false) -> Account {
        Account(userId: TestFixtures.user.id,
                isOperator: isOperator,
                termsVersion: termsVersion,
                acceptedTermsVersion: acceptedTermsVersion,
                realtimeEndpoint: realtimeEndpoint,
                attachmentsEnabled: attachmentsEnabled)
    }
}

/// The groups, moderation and account JSON exactly as the contract shows it.
extension ContractSamples {
    /// The contract event with the group the backend stamps on a game hosted in a public group.
    static let groupedEvent = """
    {"id":"evt_03","title":"Sunset 5-a-side","type":"football","startsAt":"2026-09-13T17:00:00Z",\
    "location":{"name":"Riverside Pitch 2","coordinate":{"latitude":52.529,"longitude":13.387}},\
    "capacity":10,"allowsExtraParticipants":false,"participantCount":6,"hostUserId":"seed-marta","hostName":"Marta",\
    "isJoined":false,"group":{"id":"7b1c2d3e-4f50-4a6b-8c9d-0e1f2a3b4c5d","name":"Kreuzberg Kickers",\
    "visibility":"public","isDeleted":false}}
    """
    static let group = """
    {"id":"7b1c2d3e-4f50-4a6b-8c9d-0e1f2a3b4c5d","name":"Kreuzberg Kickers","description":"Casual 5-a-side, every week",\
    "visibility":"public","type":"football","ownerName":"Marta","memberCount":34,"maxMembers":500,"channelEpoch":3,\
    "membersCanCreateEvents":true,"membersCanInvite":false,"lastMessageId":"01J8ZK7Q9X2M4N6P8R0T2V4W6Y",\
    "lastMessageAt":"2026-09-24T18:00:00Z","createdAt":"2026-06-01T10:00:00Z",\
    "membership":{"role":"admin","joinedAt":"2026-06-02T10:00:00Z",\
    "lastReadMessageId":"01J8ZK7Q9X2M4N6P8R0T2V4W6X","hasUnread":true},"kind":"group"}
    """
    /// The same group with the place its owner named, appended as Laurel does once a group has one (relevance plan 2.1).
    static let locatedGroup = group.replacingOccurrences(
        of: #""kind":"group"}"#,
        with: #""kind":"group","location":{"name":"Görlitzer Park","coordinate":{"latitude":52.4967,"longitude":13.4374}}}"#)
    /// A payload from before `kind` was emitted, like every fixture built without one: it decodes as a community.
    static let minimalGroup = """
    {"id":"g2","name":"Spree Volley","visibility":"private","ownerName":"Luca","memberCount":12,"maxMembers":12,\
    "channelEpoch":1,"membersCanCreateEvents":true,"membersCanInvite":true,"createdAt":"2026-09-01T10:00:00Z"}
    """
    static let groupPage = #"{"items":[\#(group)],"nextCursor":"eyJuYW1lTG93ZXIiOiJrIn0"}"#
    static let lastGroupPage = #"{"items":[\#(minimalGroup)]}"#
    static let member = #"{"userId":"seed-marta","displayName":"Marta","role":"owner","joinedAt":"2026-06-01T10:00:00Z"}"#
    static let memberList = #"{"items":[\#(member)]}"#
    /// `GET /api/groups/{id}/invitees`: sorted by name, one candidate per shared group or game, `isInvited` per person.
    static let inviteCandidates = """
    {"items":[{"userId":"seed-marta","displayName":"Marta","via":"group","viaName":"Kreuzberg Kickers","isInvited":false},\
    {"userId":"seed-noor","displayName":"Noor","via":"event","viaName":"Sunset 5-a-side","isInvited":true}]}
    """
    /// `201` of `POST /api/groups/{id}/invites`; the id is the invitee's inbox item id.
    static let sentInvite = """
    {"id":"01J9B4X6KQ2M8N0P3R5T7V9W1Y","groupId":"7b1c2d3e-4f50-4a6b-8c9d-0e1f2a3b4c5d","inviteeUserId":"seed-marta",\
    "inviteeName":"Marta","status":"pending","createdAt":"2026-09-29T10:00:00Z","expiresAt":"2026-10-06T10:00:00Z"}
    """
    /// `GET /api/me` as Laurel's `MeControllerIt` pins it; `attachmentsEnabled` is a primitive there, so always present
    /// (`minimalMe` is an older backend's answer without it).
    static let me = """
    {"userId":"u-1","isOperator":true,"termsVersion":2,"acceptedTermsVersion":1,\
    "realtimeEndpoint":"https://abc.appsync-api.eu-central-1.amazonaws.com/event","attachmentsEnabled":true}
    """
    static let minimalMe = #"{"userId":"u-1","isOperator":false,"termsVersion":1}"#
    /// A backend that dropped the terms fields: the account is what is left.
    static let meWithoutTerms = #"{"userId":"u-1","isOperator":false,"attachmentsEnabled":true}"#
    /// A backend that dropped every field the app decodes and ignores.
    static let meWithoutIgnoredFields = #"{"userId":"u-1","attachmentsEnabled":true,"photosEnabled":true}"#
    /// `GET /api/me/deletion-plan` (the account-deletion contract, §2, the coaches plan's sixth count and the
    /// packs' seventh): advisory counts.
    static let deletionPlan = """
    {"groupsTransferring": 2, "groupsDeleted": 1, "eventsCancelled": 1,\
     "entriesWithdrawn": 3, "tournamentsCancelled": 0, "bookingsCancelled": 4, "packsClosed": 2}
    """
    static let reportReceipt = #"{"id":"3f1a9c2b7d8e4f6a0b1c2d3e4f5a6b7c","createdAt":"2026-09-25T09:00:00Z"}"#
    static let blockedUsers = #"{"blockedUserIds":["u-7","u-9"]}"#
    static let unbanReceipt = #"{"unbanned":true}"#
    static let membershipChange = """
    {"type":"membership_changed","groupId":"g1","change":"role_changed","role":"admin","channelEpoch":4}
    """
}
