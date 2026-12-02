import Foundation

nonisolated extension AppConfig {
    /// Group chats: limits mirrored from the backend's `group-chats` knobs.
    enum GroupChats {
        /// How many people a chat holds, its creator included: the fewest it starts with and the most it ever has.
        static let memberRange = 3...50
        /// How many people the creator picks: everyone in `memberRange` but themselves.
        static let pickedRange = (memberRange.lowerBound - 1)...(memberRange.upperBound - 1)
        /// The backend's `group-chats.max-per-user`, counted over the chats a person owns; the copy of `GROUP_CHAT_LIMIT`
        /// names it.
        static let maxChats = 100
    }
}

nonisolated extension AppConfig.API.Paths {
    /// `POST {clientChatId, name, memberIds}` creates a group chat, or answers the one already under that id.
    static let groupChats = "/api/group-chats"
    /// `GET` lists the people the caller may start a chat with.
    static let groupChatCandidates = "\(groupChats)/candidates"

    /// `PUT {name}` renames the chat.
    static func groupChat(id: String) -> String {
        "\(groupChats)/\(id)"
    }

    /// `GET` lists the people the caller may add to the chat: their candidates minus its members.
    static func groupChatCandidates(id: String) -> String {
        "\(groupChat(id: id))/candidates"
    }

    /// `POST {userIds}` puts people into the chat.
    static func groupChatMembers(id: String) -> String {
        "\(groupChat(id: id))/members"
    }
}
