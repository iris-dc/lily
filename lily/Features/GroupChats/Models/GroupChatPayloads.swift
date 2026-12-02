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
