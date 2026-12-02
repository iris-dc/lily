import Foundation

/// The body of `POST /api/group-chats`; `clientChatId` becomes the chat's id.
nonisolated struct CreateGroupChatPayload: Encodable, Equatable, Sendable {
    let clientChatId: String
    let name: String
    let memberIds: [String]

    init(draft: GroupChatDraft) {
        clientChatId = draft.clientId
        name = draft.trimmedName
        memberIds = draft.memberIDs
    }
}

/// The body of `POST /api/group-chats/{id}/members`.
nonisolated struct AddGroupChatMembersPayload: Encodable, Equatable, Sendable {
    let userIds: [String]
}

/// The body of `PUT /api/group-chats/{id}`.
nonisolated struct RenameGroupChatPayload: Encodable, Equatable, Sendable {
    let name: String
}

/// The body of `POST /api/group-chats/invite-links/preview` and `/join`: the token of the link the caller holds. It
/// travels here and never in a path or a query; the value prints without it.
nonisolated struct GroupChatInviteTokenPayload: Encodable, Equatable, Sendable, CustomStringConvertible {
    let token: String

    var description: String { "GroupChatInviteTokenPayload(token: \(AppConfig.InviteLinks.redacted))" }
}

/// The answer of `POST /api/group-chats/{id}/invite-link` and of its `/reset`: the chat's link.
nonisolated struct GroupChatInviteLinkAnswer: Decodable, Equatable, Sendable {
    let url: URL
}
