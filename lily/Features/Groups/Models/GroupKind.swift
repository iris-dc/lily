import Foundation

/// What a `Group` on the wire is: a community, the direct conversation between two people, a group chat, or a
/// tournament's or an event's room, which the backend keeps as groups too so history, read markers, unread and the
/// realtime rooms need nothing of their own. Older payloads carry no `kind`; `SportGroup` reads those as `group`. A
/// kind this build does not know keeps its name: the room is still listed on Chats and offers chat and the roster
/// only, no group actions, since its rules are the backend's and not this build's to guess.
nonisolated enum GroupKind: WireNamedKind {
    case group
    case direct
    /// A tournament's room: named after it, entered and left through its entries, under the tournament's id.
    case tournament
    /// An event's room: named after it, entered and left through the event's participation, under the event's id.
    case event
    /// A chat its creator named and put people into: private, on Chats only, with none of a community's features.
    case groupChat
    case unknown(String)

    static let known: [GroupKind] = [.group, .direct, .tournament, .event, .groupChat]

    private static let groupName = "group"
    private static let directName = "direct"
    private static let tournamentName = "tournament"
    private static let eventName = "event"
    private static let groupChatName = "group_chat"

    var wireName: String {
        switch self {
        case .group: Self.groupName
        case .direct: Self.directName
        case .tournament: Self.tournamentName
        case .event: Self.eventName
        case .groupChat: Self.groupChatName
        case .unknown(let name): name
        }
    }
}
