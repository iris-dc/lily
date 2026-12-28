import Foundation

/// What an organiser fills in to create a tournament, or changes on one they run. Validated on device against the limits
/// the backend enforces (`AppConfig.Tournaments`, text lengths in UTF-16 units as the backend counts them), so a draft
/// that passes never earns a 400; `issues(now:rules:)` names what is still wrong.
nonisolated struct TournamentDraft: Equatable, Sendable, PlacePickingDraft {
    /// Chosen once per draft and sent with every attempt: the backend uses it as the tournament id, so a create
    /// repeated after a lost answer finds its tournament instead of making a second one. Lower-case, as stored.
    let clientId: String
    var name = ""
    var description = ""
    var type: EventType = .football
    var format: TournamentFormat = .singleElimination
    var teamSize = AppConfig.Tournaments.defaultTeamSize
    var maxEntries = AppConfig.Tournaments.defaultMaxEntries
    /// `nil` follows the type's default (team sports draw, racket sports do not) until the organiser chooses.
    var allowsDraws: Bool?
    var startsAt: Date
    /// `nil` closes registration at the start.
    var registrationClosesAt: Date?
    var locationName = ""
    /// The optional second line of the address (apartment, floor, entrance), appended to the stored name on the wire
    /// (`composedLocationName`); it never affects whether the place is there.
    var locationDetail = ""
    /// Starts from the user's position and is moved on the map; required.
    var coordinate: Coordinate?
    /// Whether the user chose `coordinate` on the map (or edits a stored tournament): a chosen spot is the user's
    /// own, never prepare's proposal (`PlacePickingDraft`; the wizard's dirty rule reads it).
    var spotPickedOnMap = false
    /// The name whose suggestion produced `coordinate` (`PlacePickingDraft`); never on the wire.
    var suggestedName: String?
    /// The group to host the tournament in; `nil` for one of its own. A hosted tournament takes the group's visibility.
    var group: EventGroupRef?
    var visibility: GroupVisibility = .public

    init(startsAt: Date, clientId: String = UUID().uuidString.lowercased()) {
        self.clientId = clientId
        self.startsAt = startsAt
    }

    /// The tournament as a draft, for the organiser's edit: `clientId` is its id.
    init(editing tournament: Tournament) {
        clientId = tournament.id
        name = tournament.name
        description = tournament.description ?? ""
        type = tournament.type
        format = tournament.format
        teamSize = tournament.teamSize
        maxEntries = tournament.maxEntries
        allowsDraws = tournament.allowsDraws
        startsAt = tournament.startsAt
        registrationClosesAt = tournament.registrationClosesAt
        // A stored name that carries an old detail suffix stays the address whole; the detail line starts empty.
        locationName = tournament.locationName
        coordinate = tournament.location.coordinate
        // The stored spot is the organiser's choice: an edited name alone must not move the tournament on the map.
        spotPickedOnMap = true
        group = tournament.group
        visibility = tournament.visibility
    }

    /// What a draft is judged against beyond the backend's limits: a create keeps the app's lead-time margin, an edit
    /// holds a start that moved to the future and keeps the stored one, never takes fewer entries than are already
    /// in, and once the tournament started the schedule is fixed and not judged at all.
    struct Rules: Equatable, Sendable {
        let minimumLeadTime: TimeInterval
        let minimumEntries: Int
        /// Whether the start and the deadline are judged. Not once the tournament started: the form shows them
        /// read-only and the payload repeats them as stored, which the backend compares and never re-validates.
        let judgesSchedule: Bool
        /// The deadline the tournament is stored with. Sent back as it is, it is no new instant: the backend keeps
        /// it (`InstantWindow.isKept`), so the organiser of a tournament that closed last week still edits its place.
        var storedDeadline: Date?
        /// The start the tournament is stored with. Sent back as it is, the backend holds it neither to its window
        /// nor to the future: the organiser whose players are arriving, the start a few minutes gone, still
        /// corrects the description before the draw.
        var storedStart: Date?

        static let creation = Rules(minimumLeadTime: AppConfig.Events.Creation.minimumLeadTime,
                                    minimumEntries: AppConfig.Tournaments.entriesRange.lowerBound,
                                    judgesSchedule: true)

        /// An edit: a start that moves lies the edit's margin ahead, as a game's does; never fewer entries than are
        /// in; `isLocked` once the tournament started.
        static func editing(entryCount: Int,
                            isLocked: Bool = false,
                            storedDeadline: Date? = nil,
                            storedStart: Date? = nil) -> Rules {
            Rules(minimumLeadTime: AppConfig.Events.Editing.startMargin,
                  minimumEntries: max(AppConfig.Tournaments.entriesRange.lowerBound, entryCount),
                  judgesSchedule: !isLocked,
                  storedDeadline: storedDeadline,
                  storedStart: storedStart)
        }

        /// Whether `deadline` is the stored one sent back unchanged, which the backend keeps.
        func keeps(_ deadline: Date) -> Bool {
            InstantWindow.isKept(deadline, stored: storedDeadline)
        }

        /// Whether `start` is the stored one sent back unchanged, which the backend keeps.
        func keepsStart(_ start: Date) -> Bool {
            InstantWindow.isKept(start, stored: storedStart)
        }

        /// The entries the form's stepper offers for a format under these rules.
        func entriesRange(for format: TournamentFormat) -> ClosedRange<Int> {
            let floor = max(minimumEntries, format.entriesRange.lowerBound)
            return floor...max(floor, format.entriesRange.upperBound)
        }
    }

    /// One reason a draft cannot be sent, in the order the form lays its sections out: the Tournament section (the
    /// name), Where, When, Entries, Details.
    enum Issue: CaseIterable, Hashable, Sendable {
        case nameTooShort
        case nameTooLong
        case locationNameMissing
        case locationNameTooLong
        case coordinateMissing
        /// A typed name that was never chosen: no tapped suggestion still naming the field and no spot set on the
        /// map. Free text alone creates nothing.
        case placeNotChosen
        case startsAtTooSoon
        /// A start later than the backend takes an instant (`AppConfig.TimeWindow`).
        case startsAtTooFar
        case registrationClosesAfterStart
        /// A new deadline further back than the backend takes one; the stored one is kept wherever it lies.
        case registrationClosesTooEarly
        case teamSizeOutOfRange
        case maxEntriesOutOfRange
        /// An edit asked for fewer entries than are already in.
        case maxEntriesBelowEntries
        case descriptionTooLong
    }

    var trimmedName: String { name.asName }
    /// The Where section as the shared rule judges it and the wire carries it: the composed name (the address plus
    /// the detail line) at the spot picked.
    var place: PlaceDraft { PlaceDraft(name: composedLocationName, coordinate: coordinate) }
    /// The typed address alone; the wire carries `composedLocationName`.
    var trimmedLocationName: String { locationName.asName }
    /// `nil` when nothing was written, so the payload omits the field.
    var trimmedDescription: String? { description.nonBlankTrimmed }
    var isTeam: Bool { teamSize > 1 }
    var resolvedAllowsDraws: Bool { allowsDraws ?? type.allowsDrawsByDefault }
    /// A hosted tournament's visibility is its group's; the picker's choice applies to a standalone one.
    var effectiveVisibility: GroupVisibility { group?.visibility ?? visibility }

    /// A format change pulls the entries under the new cap and up to its floor; a number that fits the new format stays,
    /// so switching back moves nothing. Only a create changes the format, and the creation floor lies under every
    /// format's own, so the format's range is the one that applies.
    mutating func select(format: TournamentFormat) {
        self.format = format
        let range = format.entriesRange
        maxEntries = min(max(maxEntries, range.lowerBound), range.upperBound)
    }

    /// The earliest start the form accepts, relative to `now`.
    static func earliestStart(now: Date, rules: Rules = .creation) -> Date {
        now.addingTimeInterval(rules.minimumLeadTime)
    }

    /// The latest start the form accepts, relative to `now`.
    static func latestStart(now: Date) -> Date {
        InstantWindow.forms.latest(now: now)
    }

    /// What the deadline picker offers, up to the start: back to the earliest a new deadline is taken (a little
    /// inside it, so the first time offered passes), and further for a stored deadline or a start before that.
    func deadlineRange(now: Date, rules: Rules) -> ClosedRange<Date> {
        min(InstantWindow.forms.pickerEarliest(now: now), rules.storedDeadline ?? startsAt, startsAt)...startsAt
    }

    /// Where the deadline lands when one is switched on: a day before the start; for a start nearer than that,
    /// halfway to it, so registration is not over the moment the tournament is made.
    static func proposedDeadline(before startsAt: Date, now: Date) -> Date {
        let dayBefore = startsAt.addingTimeInterval(-AppConfig.Tournaments.defaultDeadlineLead)
        return dayBefore > now ? dayBefore : now.addingTimeInterval(max(0, startsAt.timeIntervalSince(now)) / 2)
    }

    /// Everything that keeps the draft from being sent, in form order; empty means it can go.
    func issues(now: Date, rules: Rules = .creation) -> [Issue] {
        nameIssues() + placeIssues() + scheduleIssues(now: now, rules: rules) + entriesIssues(rules: rules) + detailIssues()
    }

    /// The Tournament section: the name.
    private func nameIssues() -> [Issue] {
        let limits = AppConfig.Tournaments.nameLength
        if trimmedName.wireLength < limits.lowerBound { return [.nameTooShort] }
        if trimmedName.wireLength > limits.upperBound { return [.nameTooLong] }
        return []
    }

    /// Where: the place name and the spot, both required; a typed name must also really be chosen — a tapped
    /// suggestion or a spot set on the map — so free text alone cannot stand for the place.
    private func placeIssues() -> [Issue] {
        var issues = place.issues(maxLength: AppConfig.Events.Creation.locationNameMaxLength).map(Issue.init)
        guard !trimmedLocationName.isEmpty, !placeChosen else { return issues }
        issues.removeAll { $0 == .coordinateMissing }
        issues.append(.placeNotChosen)
        return issues
    }

    /// When: a start that is not the stored one within what the backend takes, and the deadline before the start
    /// and not too far back.
    private func scheduleIssues(now: Date, rules: Rules) -> [Issue] {
        guard rules.judgesSchedule else { return [] }
        var issues: [Issue] = []
        if !rules.keepsStart(startsAt) {
            if startsAt < Self.earliestStart(now: now, rules: rules) { issues.append(.startsAtTooSoon) }
            if startsAt > Self.latestStart(now: now) { issues.append(.startsAtTooFar) }
        }
        guard let registrationClosesAt else { return issues }
        if registrationClosesAt >= startsAt { issues.append(.registrationClosesAfterStart) }
        if registrationClosesAt < InstantWindow.forms.earliest(now: now), !rules.keeps(registrationClosesAt) {
            issues.append(.registrationClosesTooEarly)
        }
        return issues
    }

    /// Entries: the team size and the cap.
    private func entriesIssues(rules: Rules) -> [Issue] {
        var issues: [Issue] = []
        if !AppConfig.Tournaments.teamSizeRange.contains(teamSize) { issues.append(.teamSizeOutOfRange) }
        if !format.entriesRange.contains(maxEntries) {
            issues.append(.maxEntriesOutOfRange)
        } else if maxEntries < rules.minimumEntries {
            issues.append(.maxEntriesBelowEntries)
        }
        return issues
    }

    /// Details: the description.
    private func detailIssues() -> [Issue] {
        trimmedDescription.wireLength > AppConfig.Tournaments.descriptionMaxLength ? [.descriptionTooLong] : []
    }

    /// The tournament this draft becomes once stored: the caller organises it, nobody has entered, and the room's
    /// epoch starts at one. What the mock repository and the test fake answer for a create.
    func makeTournament(organizerUserId: String, organizerName: String, coordinate: Coordinate, now: Date) -> Tournament {
        Tournament(id: clientId,
                   name: trimmedName,
                   description: trimmedDescription,
                   type: type,
                   format: format,
                   visibility: effectiveVisibility,
                   teamSize: teamSize,
                   maxEntries: maxEntries,
                   allowsDraws: resolvedAllowsDraws,
                   startsAt: startsAt,
                   registrationClosesAt: registrationClosesAt,
                   location: place.location(at: coordinate),
                   organizerUserId: organizerUserId,
                   organizerName: organizerName,
                   group: group,
                   createdAt: now)
    }
}

nonisolated extension TournamentDraft.Issue {
    /// The shared place issue under the name this form's Where section reports it by.
    fileprivate init(_ place: PlaceDraft.Issue) {
        switch place {
        // The tournament form requires both halves (`.nameAndSpot`), which never raises `.placeMissing`; the case is
        // mapped for exhaustiveness alone.
        case .nameMissing, .placeMissing: self = .locationNameMissing
        case .nameTooLong: self = .locationNameTooLong
        case .coordinateMissing: self = .coordinateMissing
        }
    }
}

nonisolated extension EventType {
    /// Whether a match may end level unless the organiser says otherwise: team sports draw, racket sports, esports
    /// and board games do not. The backend applies the same default when the field is omitted; the app always sends it.
    var allowsDrawsByDefault: Bool {
        switch self {
        case .football, .basketball, .volleyball: true
        default: false
        }
    }
}
