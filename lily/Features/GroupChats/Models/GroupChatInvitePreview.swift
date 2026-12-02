import Foundation

/// What the holder of an invite link is shown before joining: the chat's name and size and whether they are in it
/// already. Decodes the backend's answer key for key; nobody in the chat is named.
nonisolated struct GroupChatInvitePreview: Decodable, Equatable, Sendable {
    let chatId: String
    let name: String
    let memberCount: Int
    let maxMembers: Int
    let isMember: Bool

    var isFull: Bool { memberCount >= maxMembers }
    /// No room for the caller: the chat is full and they are not in it. A member opens a full chat all the same.
    var isClosedToCaller: Bool { isFull && !isMember }

    /// "Group chat · 6 members", as the chat's Chats row says it.
    var caption: String {
        AppBranding.Groups.caption([AppBranding.GroupChats.kind, AppBranding.Groups.members(memberCount)])
    }
}
