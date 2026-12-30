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

    /// A group chat's invite link, `https://<AssociatedLinks.host>/join#<token>`, opened on every host of
    /// `AssociatedLinks.acceptedHosts`. The token rides in the fragment, which no browser sends, and is a secret:
    /// whoever holds it may join, so it goes into request bodies only and into no log line.
    enum InviteLinks {
        static let path = "/join"
        /// 128 random bits as base64url without padding, the backend's pattern.
        static let tokenPattern = "^[A-Za-z0-9_-]{22}$"
        /// What a link or a token prints as, so an interpolation by mistake discloses nothing.
        static let redacted = "<redacted>"
        /// How long a copied link stays on the clipboard: long enough to switch apps and paste it, not for hours.
        static let copyLifetime: TimeInterval = 600
        /// The links of one chat that join at a time; Laurel's `invite-links.max-per-chat`. Every ask makes a
        /// link, and one more than this ends one: the asker's own oldest, else the chat's oldest.
        static let maxLivePerChat = 20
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

    /// `POST` answers the chat's invite link, made now when it has none.
    static func groupChatInviteLink(id: String) -> String {
        "\(groupChat(id: id))/invite-link"
    }

    /// `POST` ends the chat's invite link and answers a new one; owner only.
    static func groupChatInviteLinkReset(id: String) -> String {
        "\(groupChatInviteLink(id: id))/reset"
    }

    /// `POST {token}` answers what the holder of a link sees before joining.
    static let groupChatInvitePreview = "\(groupChats)/invite-links/preview"
    /// `POST {token}` puts the caller into the link's chat.
    static let groupChatInviteJoin = "\(groupChats)/invite-links/join"
}

nonisolated extension AppConfig.LaunchArguments {
    /// Takes the next argument as a link the app was opened with, e.g. `-open-url https://iskra.red/join#<token>`,
    /// on any host of `AssociatedLinks.acceptedHosts`: a UI test cannot tap a universal link.
    static let openURL = "-open-url"
}
