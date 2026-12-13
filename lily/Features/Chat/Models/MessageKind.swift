import Foundation

/// What a chat row is: something a member wrote (words and attachments, or a poll), or a system note the backend posted
/// (a game created in the group, a message pinned; in a tournament's room its start, a result, a dispute and the
/// winner; in a direct conversation a session asked of a coach and what became of it, and what became of a pack
/// of sessions). A kind this build does not know keeps its name and counts as a system note that `ChatTimeline`
/// leaves out, so a room from a newer backend still decodes and shows nothing for it rather than a wrong line.
nonisolated enum MessageKind: WireNamedKind {
    case text
    case eventCreated
    case tournamentStarted
    case matchResult
    case matchDisputed
    case tournamentCompleted
    case poll
    case messagePinned
    /// Someone asked the other person of a direct conversation, a coach, for a session; posted as the booker.
    case bookingRequested
    /// What became of a session asked for (`BookingEvent`); posted as whoever acted.
    case bookingUpdate
    /// What became of a pack of sessions asked of a coach (`PackEvent`); posted as whoever acted.
    case packUpdate
    case unknown(String)

    static let known: [MessageKind] = [
        .text, .eventCreated, .tournamentStarted, .matchResult, .matchDisputed, .tournamentCompleted, .poll, .messagePinned,
        .bookingRequested, .bookingUpdate, .packUpdate,
    ]

    private static let textName = "text"
    private static let eventCreatedName = "event_created"
    private static let tournamentStartedName = "tournament_started"
    private static let matchResultName = "match_result"
    private static let matchDisputedName = "match_disputed"
    private static let tournamentCompletedName = "tournament_completed"
    private static let pollName = "poll"
    private static let messagePinnedName = "message_pinned"
    private static let bookingRequestedName = "booking_requested"
    private static let bookingUpdateName = "booking_update"
    private static let packUpdateName = "pack_update"

    var wireName: String {
        switch self {
        case .text: Self.textName
        case .eventCreated: Self.eventCreatedName
        case .tournamentStarted: Self.tournamentStartedName
        case .matchResult: Self.matchResultName
        case .matchDisputed: Self.matchDisputedName
        case .tournamentCompleted: Self.tournamentCompletedName
        case .poll: Self.pollName
        case .messagePinned: Self.messagePinnedName
        case .bookingRequested: Self.bookingRequestedName
        case .bookingUpdate: Self.bookingUpdateName
        case .packUpdate: Self.packUpdateName
        case .unknown(let name): name
        }
    }

    /// A note about a tournament: it carries `tournamentId` and opens the tournament.
    var isTournamentNote: Bool {
        switch self {
        case .tournamentStarted, .matchResult, .matchDisputed, .tournamentCompleted: true
        case .text, .eventCreated, .poll, .messagePinned, .bookingRequested, .bookingUpdate, .packUpdate, .unknown: false
        }
    }

    /// A note about a session with a coach: it carries `booking` and opens the session's own page.
    var isBookingNote: Bool {
        switch self {
        case .bookingRequested, .bookingUpdate: true
        case .text, .eventCreated, .tournamentStarted, .matchResult, .matchDisputed, .tournamentCompleted, .poll,
             .messagePinned, .packUpdate, .unknown: false
        }
    }

    /// A note about a pack of sessions: it carries `pack` and opens the pane the pack stands on.
    var isPackNote: Bool { self == .packUpdate }

    /// A note of the coaches feature, a session's or a pack's: a build without the feature draws neither, and one
    /// that arrives live means the coaches' lists and the packs must be read again.
    var isCoachingNote: Bool { isBookingNote || isPackNote }

    /// A member wrote it, so it is a bubble: words and attachments, or a poll; everything else is the backend's note.
    var isWrittenByMember: Bool {
        switch self {
        case .text, .poll: true
        case .eventCreated, .tournamentStarted, .matchResult, .matchDisputed, .tournamentCompleted, .messagePinned,
             .bookingRequested, .bookingUpdate, .packUpdate, .unknown: false
        }
    }
}
