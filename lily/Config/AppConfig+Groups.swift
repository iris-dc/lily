import Foundation

nonisolated extension AppConfig {
    /// Groups: limits mirrored from the backend's request constraints and list behaviour.
    enum Groups {
        static let nameLength = 3...60
        static let descriptionMaxLength = 500
        /// The group's place name, the backend's `LocationDto` limit (the event form's too).
        static let locationNameMaxLength = AppConfig.Events.Creation.locationNameMaxLength
        static let maxMembers = 500
        static let maxMemberships = 50
        /// How long after its start a game's room is still listed among the caller's rooms (Laurel's
        /// `groups.mine-game-rooms-window`); an older game's chat is opened from the game.
        static let mineGameRoomsWindow: TimeInterval = 30 * .day
        static let discoverPageSize = 50
        /// How many requests one search or one scroll of Discover may spend: the page asked for, then the next
        /// while a page shows nothing new and carries a cursor. As many as the backend spends on a cell around
        /// a position (`ranking.area-max-page-queries` and the first).
        static let pageRequestsPerAsk = 4
        static let searchDebounce: Duration = .milliseconds(300)
        static let queryMaxLength = 40
    }
}

nonisolated extension AppConfig.API.Paths {
    static let groups = "/api/groups"

    static func group(id: String) -> String {
        "\(groups)/\(id)"
    }

    static func groupMembers(id: String) -> String {
        "\(group(id: id))/members"
    }

    static func groupMember(id: String, userID: String) -> String {
        "\(groupMembers(id: id))/\(userID)"
    }

    static func groupBans(id: String) -> String {
        "\(group(id: id))/bans"
    }

    static func groupBan(id: String, userID: String) -> String {
        "\(groupBans(id: id))/\(userID)"
    }

    /// `POST` sends a direct invite into the group; the invitee answers it from their inbox. `GET` lists the
    /// invites nobody answered yet, for the owner and the admins.
    static func groupInvites(id: String) -> String {
        "\(group(id: id))/invites"
    }

    /// `DELETE` withdraws the pending invite of one person.
    static func groupInvite(id: String, userID: String) -> String {
        "\(groupInvites(id: id))/\(userID)"
    }

    /// `GET` lists the people the caller may invite into the group.
    static func groupInvitees(id: String) -> String {
        "\(group(id: id))/invitees"
    }

    static func groupEvents(id: String) -> String {
        "\(group(id: id))/events"
    }
}

nonisolated extension AppConfig.API.Query {
    static let query = "q"
    static let type = "type"
    static let cursor = "cursor"
    static let limit = "limit"
}

nonisolated extension AppConfig.LaunchArguments {
    /// Takes the next argument as the user id of every mock sign-in, so two simulators can act as two users.
    static let mockUserID = "-mock-user-id"
}
