import Foundation
import Observation

/// Owns the draft of a new tournament and sends it once. The draft judges itself (`TournamentDraft.issues`); this
/// decides when it may go, keeps a second tap from sending it twice, and hands the created tournament on.
@Observable
final class CreateTournamentViewModel {
    var draft: TournamentDraft
    private(set) var isSubmitting = false
    /// Set once the backend answered; the sheet dismisses when it appears.
    private(set) var created: TournamentDetail?
    /// The groups the caller may host a tournament in, read from the store on `prepare()`.
    private(set) var eligibleGroups: [EventGroupRef] = []
    private(set) var belongsToGroups = false
    /// Whether `prepare()` has read the groups store; the wizard's hosting-group page explains an empty list only
    /// after that.
    private(set) var hasLoadedGroups = false
    /// Set when the sheet opened from a group's Tournaments segment: the draft is stamped with it, read-only.
    let lockedGroup: EventGroupRef?

    private let repository: any TournamentRepository
    private let locationService: any LocationService
    private let geocoder: any GeocodingService
    private let groups: MyGroupsStore
    /// The user's position as `prepare()` read it: the place lookups' bias once the draft has no spot of its own.
    private var position: Coordinate?
    private let logger: any Logging
    private let now: () -> Date
    private let pushOptIn: any PushOptIn
    private let onCreated: @MainActor (TournamentDetail) -> Void
    private let flow: CreateFlow<TournamentDetail>

    init(repository: any TournamentRepository,
         identity: any IdentityProvider,
         locationService: any LocationService,
         geocoder: any GeocodingService,
         groups: MyGroupsStore,
         errorCenter: ErrorCenter,
         logger: any Logging,
         now: @escaping () -> Date = { .now },
         pushOptIn: any PushOptIn = NoPushOptIn(),
         lockedGroup: EventGroupRef? = nil,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay,
         onCreated: @escaping @MainActor (TournamentDetail) -> Void) {
        self.repository = repository
        self.locationService = locationService
        self.geocoder = geocoder
        self.groups = groups
        self.logger = logger
        self.now = now
        self.pushOptIn = pushOptIn
        self.lockedGroup = lockedGroup
        self.onCreated = onCreated
        flow = CreateFlow(noun: "tournament",
                          category: .tournaments,
                          logger: logger,
                          tryAgainDelay: tryAgainDelay,
                          report: { errorCenter.report($0) },
                          isExpected: { $0 == .tournamentLimit || $0.isRateLimit },
                          leavesOutcomeUnknown: { $0 == .network || $0 == .tournamentCreationFailed },
                          notFound: .tournamentNotFound,
                          lookup: { try await repository.tournament(id: $0) },
                          isOurs: { $0.tournament.isOrganized(by: identity.currentUserID) })
        self.draft = TournamentDraft(startsAt: Self.defaultStart(now: now()))
        self.draft.group = lockedGroup
    }

    var issues: [TournamentDraft.Issue] { draft.issues(now: now()) }
    var canSubmit: Bool { !isSubmitting && issues.isEmpty }
    var isDone: Bool { created != nil }
    var earliestStart: Date { TournamentDraft.earliestStart(now: now()) }
    var latestStart: Date { TournamentDraft.latestStart(now: now()) }
    var deadlineRange: ClosedRange<Date> { draft.deadlineRange(now: now(), rules: .creation) }
    func proposedDeadline() -> Date { TournamentDraft.proposedDeadline(before: draft.startsAt, now: now()) }
    var entriesRange: ClosedRange<Int> { TournamentDraft.Rules.creation.entriesRange(for: draft.format) }
    /// A new tournament's format, team size and visibility are the organiser's to choose.
    var isLocked: Bool { false }
    var allowsStructureChanges: Bool { true }
    var showsGroupRow: Bool { lockedGroup != nil || belongsToGroups }
    var explainsNoEligibleGroups: Bool { lockedGroup == nil && belongsToGroups && eligibleGroups.isEmpty }

    /// Reads the groups the caller may host in (no request) and proposes the user's position as the place.
    func prepare() async {
        eligibleGroups = groups.eligibleForEvents.map(\.ref)
        belongsToGroups = !groups.communities.isEmpty
        hasLoadedGroups = true
        guard draft.coordinate == nil else { return }
        let position = await locationService.currentLocation()
        self.position = position
        if draft.coordinate == nil { draft.coordinate = position }
        logger.debug(.location, position == nil ? "No position for the new tournament; the spot is set on the map"
                                                : "New tournament proposed at the user's position")
    }

    /// Biased to the draft's spot, else the user's position, so a venue name finds the one nearby.
    func placeSuggestions(for query: String) async -> [PlaceSuggestion] {
        await geocoder.suggestions(for: query, near: draft.coordinate ?? position)
    }

    /// Sends the draft. A call while one is in flight is dropped; a dismissed sheet stays quiet; a failure goes to the
    /// popup unless the backend turns out to have the tournament already (`CreateFlow`: the same `clientId` travels
    /// with every attempt, so the lookup after a lost answer finds what the backend stored, and a reused id is updated
    /// with every field the PUT carries; the structure it cannot carry keeps the first tap's, see `noteStructureKept`).
    func submit() async {
        guard canSubmit else { return }
        isSubmitting = true
        defer { isSubmitting = false }
        let created = await flow.submit(clientID: draft.clientId,
                                        details: CreateTournamentPayload(draft: draft),
                                        describing: { "(\($0.tournament.entriesDescription))\(groupSuffix($0))" },
                                        send: { try await repository.create(draft) },
                                        update: { try await repository.update(id: draft.clientId, draft) })
        if let created { await accept(created) }
    }

    private func accept(_ detail: TournamentDetail) async {
        noteStructureKept(by: detail.tournament)
        created = detail
        onCreated(detail)
        await pushOptIn.offerReminders()
    }

    /// The update after a reused id carries neither the format, the team size, the visibility nor the group
    /// (`UpdateTournamentPayload`, like Laurel's request), so a repeat whose edit changed one keeps the first tap's and
    /// the screen shows the backend's. The visibility is the draft's own only without a group, whose own it inherits.
    private func noteStructureKept(by tournament: Tournament) {
        var kept: [String] = []
        if tournament.format != draft.format { kept.append("format") }
        if tournament.teamSize != draft.teamSize { kept.append("team size") }
        if draft.group == nil, tournament.visibility != draft.visibility { kept.append("visibility") }
        if tournament.group?.id != draft.group?.id { kept.append("group") }
        for field in kept {
            logger.warning(.tournaments, "Tournament \(tournament.id) keeps its \(field); the draft named another")
        }
    }

    private func groupSuffix(_ detail: TournamentDetail) -> String {
        detail.tournament.group.map { " in group \($0.id)" } ?? ""
    }

    /// `AppConfig.Tournaments.defaultStartOffset` ahead, rounded up to the next full hour.
    private static func defaultStart(now: Date) -> Date {
        Calendar.current.nextFullHour(after: now.addingTimeInterval(AppConfig.Tournaments.defaultStartOffset))
    }
}

extension CreateTournamentViewModel: TournamentDraftEditing {}
