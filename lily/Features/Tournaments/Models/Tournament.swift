import Foundation

/// Decodes the backend's `Tournament` directly: same keys, same optionality. The place and the group ref are the
/// event's types, as the backend reuses its `LocationDto` and `GroupRefDto`. The mutating copies are what the mock
/// repository answers; the backend builds the same shapes.
nonisolated struct Tournament: Identifiable, Hashable, Codable, Sendable {
    let id: String
    private(set) var name: String
    private(set) var description: String?
    let type: EventType
    let format: TournamentFormat
    private(set) var status: TournamentStatus
    /// A group-hosted tournament inherits its group's; a standalone one picks its own.
    let visibility: GroupVisibility
    /// One means players enter alone; more means a captain names a team and teammates join it.
    let teamSize: Int
    private(set) var maxEntries: Int
    private(set) var entryCount: Int
    private(set) var allowsDraws: Bool
    private(set) var startsAt: Date
    /// Entries close here when set, at the start otherwise.
    private(set) var registrationClosesAt: Date?
    private(set) var location: EventLocation
    private(set) var organizerUserId: String
    let organizerName: String
    /// The organizer's account was deleted (the deletion contract's tombstone, mapped by `Tombstone`): the stored
    /// `organizerName` is the placeholder, and no profile opens behind it. Absent unless true.
    let deleted: Bool?
    let group: EventGroupRef?
    /// The room's epoch; the chat channel is `rooms/<id>/<channelEpoch>`.
    private(set) var channelEpoch: Int
    /// The caller's entry, for a signed-in caller who has one.
    private(set) var myEntryId: String?
    private(set) var winnerEntryId: String?
    private(set) var startedAt: Date?
    private(set) var completedAt: Date?
    let createdAt: Date
    private(set) var updatedAt: Date?

    init(id: String,
         name: String,
         description: String? = nil,
         type: EventType,
         format: TournamentFormat,
         status: TournamentStatus = .registration,
         visibility: GroupVisibility = .public,
         teamSize: Int = 1,
         maxEntries: Int,
         entryCount: Int = 0,
         allowsDraws: Bool = false,
         startsAt: Date,
         registrationClosesAt: Date? = nil,
         location: EventLocation,
         organizerUserId: String,
         organizerName: String,
         deleted: Bool? = nil,
         group: EventGroupRef? = nil,
         channelEpoch: Int = 1,
         myEntryId: String? = nil,
         winnerEntryId: String? = nil,
         startedAt: Date? = nil,
         completedAt: Date? = nil,
         createdAt: Date,
         updatedAt: Date? = nil) {
        self.id = id
        self.name = name
        self.description = description
        self.type = type
        self.format = format
        self.status = status
        self.visibility = visibility
        self.teamSize = teamSize
        self.maxEntries = maxEntries
        self.entryCount = entryCount
        self.allowsDraws = allowsDraws
        self.startsAt = startsAt
        self.registrationClosesAt = registrationClosesAt
        self.location = location
        self.organizerUserId = organizerUserId
        self.organizerName = organizerName
        self.deleted = deleted
        self.group = group
        self.channelEpoch = channelEpoch
        self.myEntryId = myEntryId
        self.winnerEntryId = winnerEntryId
        self.startedAt = startedAt
        self.completedAt = completedAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var isTeam: Bool { teamSize > 1 }
    var isPublic: Bool { visibility == .public }
    var hasEntered: Bool { myEntryId != nil }
    /// When the backend last wrote the tournament: which of two copies is the newer one.
    var lastChangedAt: Date { updatedAt ?? createdAt }
    var isFull: Bool { entryCount >= maxEntries }
    var locationName: String { location.name }
    /// Explore lists public tournaments in registration; a private one is found on Home and under its group.
    var isListed: Bool { isPublic && status == .registration }
    var fillRatio: Double { min(1, Double(entryCount) / Double(max(maxEntries, 1))) }
    /// Amber warns that the field is nearly full: three quarters in with a place still free.
    var isNearlyFull: Bool { !isFull && fillRatio >= AppConfig.Events.nearlyFullRatio }
    var canStart: Bool { status == .registration && entryCount >= format.minimumEntriesToStart }
    /// Whether a match may end level: a knockout match always needs a winner, whatever `allowsDraws` says (the backend
    /// refuses a draw there); a round robin follows the setting.
    var permitsDraws: Bool { allowsDraws && format == .roundRobin }
    /// "3 of 8 teams" or "6 of 12 players".
    var entriesText: String { AppBranding.Tournaments.entries(entryCount, of: maxEntries, teamSize: teamSize) }
    /// For log lines: the shape of the field, never a name.
    var entriesDescription: String {
        isTeam ? "\(entryCount) of \(maxEntries) teams of \(teamSize)" : "\(entryCount) of \(maxEntries) players"
    }
    /// Carries this copy as the preview, so the detail draws it the moment it is pushed and fetches behind it.
    var destination: TournamentDestination { TournamentDestination(id: id, name: name, preview: self) }

    func isOrganized(by userID: String?) -> Bool {
        userID != nil && organizerUserId == userID
    }

    /// Entries are taken while in registration and, with a deadline, before it.
    func isRegistrationOpen(now: Date) -> Bool {
        status == .registration && (registrationClosesAt.map { now < $0 } ?? true)
    }

    /// The words before the deadline's date: "Registration closes" while it lies ahead, "Registration closed" once
    /// it has passed.
    func deadlineCaption(now: Date) -> String {
        let isAhead = registrationClosesAt.map { now < $0 } ?? true
        return isAhead ? AppBranding.Tournaments.registrationCloses : AppBranding.Tournaments.registrationClosed
    }

    /// Meters from `origin`, or `nil` when the user's position is unknown.
    func distance(from origin: Coordinate?) -> Measurement<UnitLength>? {
        location.distance(from: origin)
    }

    /// After an entry joined or left: the count and the caller's own entry as the backend now sees them.
    func updatingEntries(count: Int, myEntryId: String?, channelEpoch: Int? = nil, at date: Date) -> Tournament {
        var copy = self
        copy.entryCount = count
        copy.myEntryId = myEntryId
        copy.channelEpoch = channelEpoch ?? self.channelEpoch
        copy.updatedAt = date
        return copy
    }

    /// The mock stores the caller as a marker: the organiser's seat is read as the signed-in user where the marker holds
    /// it, and the caller's entry is set. A `nil` caller keeps the marker, as the mock's answer to a guest does.
    func replacingOrganizer(_ marker: String, with userID: String?, myEntryId: String?) -> Tournament {
        var copy = self
        if organizerUserId == marker, let userID { copy.organizerUserId = userID }
        copy.myEntryId = myEntryId
        return copy
    }

    /// The organiser's edit: every field the draft may change; the backend keeps the rest.
    func updating(with draft: TournamentDraft, at date: Date) -> Tournament {
        var copy = self
        copy.name = draft.trimmedName
        copy.description = draft.trimmedDescription
        copy.startsAt = draft.startsAt
        copy.registrationClosesAt = draft.registrationClosesAt
        copy.location = draft.place.location(at: draft.coordinate ?? location.coordinate)
        copy.allowsDraws = draft.resolvedAllowsDraws
        copy.maxEntries = draft.maxEntries
        copy.updatedAt = date
        return copy
    }

    func starting(at date: Date) -> Tournament {
        var copy = self
        copy.status = .inProgress
        copy.startedAt = date
        copy.updatedAt = date
        return copy
    }

    func completing(winnerEntryId: String, at date: Date) -> Tournament {
        var copy = self
        copy.status = .completed
        copy.winnerEntryId = winnerEntryId
        copy.completedAt = date
        copy.updatedAt = date
        return copy
    }

    /// Another winner for a tournament that is over, after a correction; its end stays when it was.
    func recrowning(winnerEntryId: String, at date: Date) -> Tournament {
        var copy = self
        copy.winnerEntryId = winnerEntryId
        copy.updatedAt = date
        return copy
    }

    func cancelling(at date: Date) -> Tournament {
        var copy = self
        copy.status = .cancelled
        copy.updatedAt = date
        return copy
    }
}

/// Which slice of tournaments a list shows.
nonisolated enum TournamentScope: Hashable, Sendable {
    /// Public tournaments in registration, ranked around the position, by start without one; Explore.
    case upcoming
    /// Every tournament whose room the caller is in; Home.
    case mine
    /// A group's tournaments, by start; its Tournaments segment.
    case group(id: String)

    /// The `scope` query value; `nil` for a group's tournaments, a resource of their own (`Paths.groupTournaments`).
    var wireName: String? {
        switch self {
        case .upcoming: "upcoming"
        case .mine: "mine"
        case .group: nil
        }
    }

    /// The list's name in its snapshot's file (`ListSnapshotKey`).
    var snapshotList: String {
        switch self {
        case .upcoming: AppConfig.Lists.upcomingTournamentsSnapshot
        case .mine: AppConfig.Lists.mineTournamentsSnapshot
        case .group(let id): AppConfig.Lists.groupTournamentsSnapshot(id)
        }
    }
}

/// A tournament's detail, pushed from a card, a tile, a chat's info button or a room row. An opener that holds the
/// tournament hands it over as `preview`, and the detail draws its header and facts at once while the entries and
/// matches load; one that knows the id and the name alone shows the name until the detail answers, like
/// `UserProfileDestination`. A system row about a match names it, and the detail opens it.
nonisolated struct TournamentDestination: Hashable, Sendable {
    let id: String
    let name: String
    let matchID: String?
    /// The opener's copy of the tournament, as fresh as the list it came from.
    let preview: Tournament?
    /// `.fromChat` when the tournament's room is one Back away, where "Open chat" would only push the same chat again.
    let context: GroupDetailContext

    init(id: String,
         name: String,
         matchID: String? = nil,
         preview: Tournament? = nil,
         context: GroupDetailContext = .standalone) {
        self.id = id
        self.name = name
        self.matchID = matchID
        self.preview = preview
        self.context = context
    }
}

/// Pushes the Discover tournaments screen; a value with no payload, so a `NavigationLink` can name it.
nonisolated struct DiscoverTournamentsDestination: Hashable, Sendable {}

nonisolated extension Tournament {
    /// After somebody left the room of a tournament past registration: the epoch the room and the root share
    /// moves. Nothing a reader shows changed, so `updatedAt` stays where it was.
    func rotatingRoomEpoch() -> Tournament {
        var copy = self
        copy.channelEpoch += 1
        return copy
    }
}
