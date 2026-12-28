import Foundation
import Testing
@testable import lily

struct TournamentDraftTests {
    private static let now = Date(timeIntervalSince1970: 1_800_000_000)

    /// The format picker offers what this build can draw; a format a newer backend sends is never among them.
    @Test func theFormatPickerOffersTheKnownFormatsOnly() {
        #expect(TournamentFormat.known == [.singleElimination, .roundRobin])
    }

    @Test func aCompleteDraftHasNoIssues() {
        let draft = TournamentDraft.fixture(now: Self.now)
        #expect(draft.issues(now: Self.now).isEmpty)
        #expect(draft.resolvedAllowsDraws, "football draws by default")
        #expect(draft.effectiveVisibility == .public && !draft.isTeam)
    }

    /// The form's sections top to bottom: Tournament (the name), Where, When, Entries, Details.
    @Test func issuesComeInFormOrder() {
        var draft = TournamentDraft(startsAt: Self.now, clientId: "id")
        draft.teamSize = 12
        draft.maxEntries = 1
        draft.registrationClosesAt = Self.now.addingTimeInterval(3600)
        draft.description = String(repeating: "x", count: AppConfig.Tournaments.descriptionMaxLength + 1)

        #expect(draft.issues(now: Self.now) == [.nameTooShort, .locationNameMissing, .coordinateMissing, .startsAtTooSoon,
                                                .registrationClosesAfterStart, .teamSizeOutOfRange, .maxEntriesOutOfRange,
                                                .descriptionTooLong])
    }

    @Test func textLimitsCountUTF16UnitsLikeTheBackend() {
        var draft = TournamentDraft.fixture(now: Self.now)
        draft.name = String(repeating: "😀", count: 30)
        #expect(draft.name.count == 30 && draft.name.wireLength == 60)
        #expect(!draft.issues(now: Self.now).contains(.nameTooLong))
        draft.name += "😀"
        #expect(draft.issues(now: Self.now).contains(.nameTooLong))
    }

    /// A round robin takes at most twelve entries; a bracket sixty-four.
    @Test func theEntriesCapFollowsTheFormat() {
        var draft = TournamentDraft.fixture(now: Self.now)
        draft.format = .roundRobin
        draft.maxEntries = 13
        #expect(draft.issues(now: Self.now) == [.maxEntriesOutOfRange])
        draft.format = .singleElimination
        #expect(draft.issues(now: Self.now).isEmpty)
        draft.maxEntries = 65
        #expect(draft.issues(now: Self.now) == [.maxEntriesOutOfRange])
        #expect(TournamentDraft.Rules.creation.entriesRange(for: .roundRobin) == 3...12)
        #expect(TournamentDraft.Rules.editing(entryCount: 5).entriesRange(for: .singleElimination) == 5...64)
    }

    @Test func aRoundRobinDraftNeedsAtLeastThreeEntries() {
        var draft = TournamentDraft.fixture(now: Self.now)
        draft.format = .roundRobin
        draft.maxEntries = 2
        #expect(draft.issues(now: Self.now) == [.maxEntriesOutOfRange])
        let hint = AppBranding.Tournaments.Create.message(for: .maxEntriesOutOfRange, format: .roundRobin)
        #expect(hint.contains("3") && hint.contains("12"), "the hint names the round robin's bounds: \(hint)")
        draft.format = .singleElimination
        #expect(draft.issues(now: Self.now).isEmpty, "a bracket starts at two")
        #expect(TournamentDraft.Rules.editing(entryCount: 1).entriesRange(for: .roundRobin) == 3...12)
        #expect(TournamentDraft.Rules.editing(entryCount: 5).entriesRange(for: .roundRobin) == 5...12)
    }

    @Test func switchingToARoundRobinRaisesTwoEntriesToItsFloor() {
        var draft = TournamentDraft.fixture(now: Self.now)
        draft.maxEntries = 2
        draft.select(format: .roundRobin)
        #expect(draft.maxEntries == 3 && !draft.issues(now: Self.now).contains(.maxEntriesOutOfRange))
        draft.select(format: .singleElimination)
        #expect(draft.maxEntries == 3, "switching back lowers nothing")
    }

    @Test func changingTheFormatClampsTheEntries() {
        var draft = TournamentDraft.fixture(now: Self.now)
        draft.maxEntries = 64
        draft.select(format: .roundRobin)
        #expect(draft.format == .roundRobin && draft.maxEntries == 12)
        #expect(!draft.issues(now: Self.now).contains(.maxEntriesOutOfRange))
        draft.select(format: .singleElimination)
        #expect(draft.format == .singleElimination && draft.maxEntries == 12, "switching back raises nothing")

        var underTheCap = TournamentDraft.fixture(now: Self.now)
        underTheCap.maxEntries = 8
        underTheCap.select(format: .roundRobin)
        #expect(underTheCap.maxEntries == 8, "under the cap nothing moves")
    }

    /// An edit keeps the game edit's margin in place of the create's lead, and never fewer entries than are in.
    @Test func editingRulesFloorTheEntriesAndKeepOnlyTheMargin() {
        let margin = AppConfig.Events.Editing.startMargin
        let tournament = Tournament.fixture(entryCount: 6, startsAt: Self.now.addingTimeInterval(margin))
        var draft = TournamentDraft(editing: tournament)
        let rules = TournamentDraft.Rules.editing(entryCount: 6)
        #expect(draft.issues(now: Self.now, rules: rules).isEmpty)
        #expect(TournamentDraft.earliestStart(now: Self.now, rules: rules) == Self.now.addingTimeInterval(margin),
                "the backend refuses a start that is not ahead of its own clock: the margin covers the round trip")
        #expect(draft.issues(now: Self.now) == [.startsAtTooSoon], "the creation rules want fifteen minutes")
        draft.startsAt = Self.now.addingTimeInterval(margin - 1)
        #expect(draft.issues(now: Self.now, rules: rules) == [.startsAtTooSoon], "a moved start inside the margin")
        draft.startsAt = tournament.startsAt
        draft.maxEntries = 5
        #expect(draft.issues(now: Self.now, rules: rules) == [.maxEntriesBelowEntries])
    }

    /// The organiser of an open tournament whose planned start has passed still edits it: the start goes back as
    /// stored, which the backend keeps. Moved, it is a new instant and lies ahead.
    @Test func anOpenEditKeepsTheStoredStartBehindNow() {
        let stored = Self.now.addingTimeInterval(-10 * .minute)
        let tournament = Tournament.fixture(entryCount: 6, startsAt: stored)
        let rules = TournamentDraft.Rules.editing(entryCount: 6, storedStart: stored)
        var draft = TournamentDraft(editing: tournament)
        draft.description = "Court 3, behind the hall"

        #expect(draft.issues(now: Self.now, rules: rules).isEmpty)
        #expect(rules.keepsStart(stored) && rules.keepsStart(stored.addingTimeInterval(0.4)))
        #expect(draft.issues(now: Self.now, rules: .editing(entryCount: 6)) == [.startsAtTooSoon],
                "nothing stored, nothing kept")

        draft.startsAt = stored.addingTimeInterval(.minute)
        #expect(draft.issues(now: Self.now, rules: rules) == [.startsAtTooSoon], "a new instant is judged")
        draft.startsAt = Self.now.addingTimeInterval(AppConfig.Events.Editing.startMargin)
        #expect(draft.issues(now: Self.now, rules: rules).isEmpty)
    }

    /// Once the tournament started its schedule is sent as stored, so a start that has passed is no issue for a rename.
    @Test func aLockedEditDoesNotJudgeTheSchedule() {
        let started = Tournament.fixture(status: .inProgress, entryCount: 6, startsAt: Self.now.addingTimeInterval(-86_400))
        var draft = TournamentDraft(editing: started)
        draft.name = "Wednesday Table Tennis"
        #expect(draft.issues(now: Self.now, rules: .editing(entryCount: 6)) == [.startsAtTooSoon])
        #expect(draft.issues(now: Self.now, rules: .editing(entryCount: 6, isLocked: true)).isEmpty)
        #expect(!TournamentDraft.Rules.editing(entryCount: 6, isLocked: true).judgesSchedule)
        #expect(TournamentDraft.Rules.creation.judgesSchedule && TournamentDraft.Rules.editing(entryCount: 6).judgesSchedule)
    }

    @Test func editingADraftRoundTripsThroughTheTournament() {
        let tournament = Tournament.fixture(allowsDraws: true, registrationClosesAt: Self.now.addingTimeInterval(1000))
        var draft = TournamentDraft(editing: tournament)
        #expect(draft.clientId == tournament.id && draft.allowsDraws == true)
        #expect(draft.registrationClosesAt == tournament.registrationClosesAt)
        draft.name = "Renamed"
        draft.registrationClosesAt = nil
        let updated = tournament.updating(with: draft, at: Self.now)
        #expect(updated.name == "Renamed" && updated.registrationClosesAt == nil && updated.id == tournament.id)
        #expect(updated.entryCount == tournament.entryCount && updated.updatedAt == Self.now)
    }

    @Test func makeTournamentIsTheStoredShapeOfADraft() {
        var draft = TournamentDraft.fixture(now: Self.now)
        draft.group = EventGroupRef(id: "g", name: "Kickers", visibility: .private, isDeleted: false)
        draft.teamSize = 5
        draft.allowsDraws = false
        let tournament = draft.makeTournament(organizerUserId: "u-1",
                                              organizerName: "You",
                                              coordinate: AppConfig.Location.mockCenter,
                                              now: Self.now)
        #expect(tournament.id == draft.clientId && tournament.visibility == .private && tournament.entryCount == 0)
        #expect(tournament.status == .registration && tournament.organizerUserId == "u-1" && !tournament.allowsDraws)
        #expect(tournament.group?.id == "g" && tournament.isTeam && tournament.createdAt == Self.now && !tournament.isListed)
    }

    /// A day before the start; for a start within a day, halfway to it: a deadline of "now" would make a
    /// tournament whose registration is over before anybody saw it.
    @Test func theDeadlineProposalStaysAheadOfNow() {
        let soon = Self.now.addingTimeInterval(3600)
        #expect(TournamentDraft.proposedDeadline(before: soon, now: Self.now) == Self.now.addingTimeInterval(1800))
        let lead = AppConfig.Tournaments.defaultDeadlineLead
        let inADay = Self.now.addingTimeInterval(lead)
        #expect(TournamentDraft.proposedDeadline(before: inADay, now: Self.now) == Self.now.addingTimeInterval(lead / 2),
                "a day's lead that lands on now is no lead")
        let far = Self.now.addingTimeInterval(10 * 86_400)
        #expect(TournamentDraft.proposedDeadline(before: far, now: Self.now) == far.addingTimeInterval(-lead))
        let gone = Self.now.addingTimeInterval(-3600)
        #expect(TournamentDraft.proposedDeadline(before: gone, now: Self.now) == Self.now, "never behind now")

        var draft = TournamentDraft.fixture(now: Self.now)
        draft.startsAt = Self.now.addingTimeInterval(AppConfig.Events.Creation.minimumLeadTime)
        draft.registrationClosesAt = TournamentDraft.proposedDeadline(before: draft.startsAt, now: Self.now)
        #expect(draft.issues(now: Self.now).isEmpty)
        #expect(draft.registrationClosesAt.map { $0 > Self.now && $0 < draft.startsAt } == true)
    }

    /// Round 5: a typed name alone is no place — the organiser picks a suggestion or sets the spot; the detail line
    /// joins the stored name on the wire.
    @Test func aTypedPlaceMustBeChosenAndTheDetailJoinsTheName() {
        var draft = TournamentDraft.fixture(now: Self.now)
        draft.spotPickedOnMap = false
        #expect(draft.issues(now: Self.now) == [.placeNotChosen])

        draft.apply(PlaceSuggestion(title: "Görlitzer Park pitch", subtitle: nil, coordinate: AppConfig.Location.mockCenter))
        draft.locationDetail = "pitch 2"
        #expect(draft.issues(now: Self.now).isEmpty, "the detail never affects whether the place is there")
        let made = draft.makeTournament(organizerUserId: "u-1",
                                        organizerName: "You",
                                        coordinate: AppConfig.Location.mockCenter,
                                        now: Self.now)
        #expect(made.locationName == "Görlitzer Park pitch, pitch 2")
        #expect(AppBranding.Tournaments.Create.message(for: .placeNotChosen, format: draft.format)
                    == AppBranding.Events.Create.placeNotChosen)
    }

    @Test func drawsDefaultPerType() {
        #expect(EventType.football.allowsDrawsByDefault && EventType.basketball.allowsDrawsByDefault)
        #expect(!EventType.tennis.allowsDrawsByDefault && !EventType.esports.allowsDrawsByDefault)
        #expect(!EventType.boardGames.allowsDrawsByDefault)
        var draft = TournamentDraft.fixture(now: Self.now)
        draft.type = .tennis
        #expect(!draft.resolvedAllowsDraws)
        draft.allowsDraws = true
        #expect(draft.resolvedAllowsDraws, "the organiser's choice wins over the default")
    }
    /// The shared place bookkeeping (`PlacePickingDraft`): a suggestion is a proposal, a map pick the organiser's
    /// choice, and an edited tournament starts with its spot picked.
    @Test func thePlaceBookkeepingMirrorsTheEventDrafts() {
        var draft = TournamentDraft(startsAt: Self.now, clientId: "id")
        let park = PlaceSuggestion(title: "Görlitzer Park", subtitle: nil, coordinate: AppConfig.Location.mockCenter)
        draft.apply(park)
        #expect(draft.locationName == "Görlitzer Park" && draft.coordinate == park.coordinate && !draft.spotPickedOnMap)
        #expect(draft.placeSuggestionQuery == nil, "the name a suggestion just set is not asked about")

        draft.pickSpot(Coordinate(latitude: 54.35, longitude: 18.65))
        #expect(draft.spotPickedOnMap && draft.suggestedName == nil)

        #expect(TournamentDraft(editing: .fixture()).spotPickedOnMap)
    }
}
