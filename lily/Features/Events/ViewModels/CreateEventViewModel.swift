import Foundation
import Observation

/// Owns the draft of a new game and sends it once. The draft judges itself (`EventDraft.issues`); this decides when it
/// may go, keeps a second tap from sending it twice, and hands the created event to the list behind the sheet.
@Observable
final class CreateEventViewModel {
    var draft: EventDraft
    private(set) var isSubmitting = false
    /// Set once the backend answered; the sheet dismisses when it appears.
    private(set) var createdEvent: SportEvent?
    /// The groups the caller may host a game in, read from the store on `prepare()`; the form's picker offers them.
    private(set) var eligibleGroups: [EventGroupRef] = []
    /// Whether `prepare()` has read the groups store; until then nothing says the user has no group to host in.
    private(set) var hasLoadedGroups = false
    /// Set when the sheet opened from a group's Events segment: the draft is stamped with it and the form shows it
    /// read-only instead of the picker.
    let lockedGroup: EventGroupRef?
    /// The user's position as `prepare()` read it: the place lookups' bias once the draft has no spot of its own.
    private var position: Coordinate?
    /// Moved when a submit found the draft no longer passing. The clock is not observed, so a start that aged past
    /// its margin while the form stood open changes nothing on screen by itself: this makes the views read the
    /// issues again, and the button and the hint then say what the tap could not do.
    private var issueChecks = 0

    private let repository: any EventRepository
    private let locationService: any LocationService
    /// Names a spot the host set on the map without a name, on submit.
    private let places: PlaceResolver
    private let geocoder: any GeocodingService
    private let groups: MyGroupsStore
    private let logger: any Logging
    /// A `.network` or `.eventCreationFailed` leaves the outcome unknown; the game is ours when the caller hosts what
    /// the backend holds under the draft's id (another host's, the backend's `EVENT_ID_TAKEN`, keeps the failure); a
    /// `.createIdReused` sends the draft as an update under that id.
    private let flow: CreateFlow<SportEvent>
    private let now: () -> Date
    /// Asked after a successful create: the host wants the reminder too.
    private let pushOptIn: any PushOptIn
    private let onCreated: @MainActor (SportEvent) -> Void

    init(repository: any EventRepository,
         identity: any IdentityProvider,
         locationService: any LocationService,
         geocoder: any GeocodingService,
         groups: MyGroupsStore,
         errorCenter: ErrorCenter,
         logger: any Logging,
         now: @escaping () -> Date = { .now },
         currencyCode: String,
         pushOptIn: any PushOptIn = NoPushOptIn(),
         lockedGroup: EventGroupRef? = nil,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay,
         onCreated: @escaping @MainActor (SportEvent) -> Void) {
        self.repository = repository
        self.locationService = locationService
        places = PlaceResolver(geocoder: geocoder, logger: logger)
        self.geocoder = geocoder
        self.groups = groups
        self.logger = logger
        self.now = now
        self.pushOptIn = pushOptIn
        self.lockedGroup = lockedGroup
        self.onCreated = onCreated
        flow = CreateFlow(noun: "event",
                          category: .events,
                          logger: logger,
                          tryAgainDelay: tryAgainDelay,
                          report: { errorCenter.report($0) },
                          isExpected: { $0 == .eventLimit || $0.isRateLimit },
                          leavesOutcomeUnknown: { $0 == .network || $0 == .eventCreationFailed },
                          notFound: .eventNotFound,
                          lookup: { try await repository.event(id: $0) },
                          isOurs: { $0.hostUserId != nil && $0.hostUserId == identity.currentUserID })
        self.draft = EventDraft(startsAt: Self.defaultStart(now: now()), currencyCode: currencyCode)
        self.draft.group = lockedGroup
    }

    /// Everything still wrong with the draft, in field order.
    var issues: [EventDraft.Issue] {
        _ = issueChecks
        return draft.issues(now: now())
    }

    /// Biased to the draft's spot, else the user's position, so a venue name finds the one nearby.
    func placeSuggestions(for query: String) async -> [PlaceSuggestion] {
        await geocoder.suggestions(for: query, near: draft.coordinate ?? position)
    }

    var canSubmit: Bool { !isSubmitting && issues.isEmpty }

    var isDone: Bool { createdEvent != nil }

    /// The earliest start the date picker offers.
    var earliestStart: Date { EventDraft.earliestStart(now: now()) }

    var latestTime: Date { EventDraft.latestTime(now: now()) }

    var earliestFinish: Date { EventDraft.earliestFinish(now: now()) }

    var capacityRange: ClosedRange<Int> { EventDraft.Rules.creation.capacityRange(for: draft.playerLimit) }

    /// Reads the groups the caller may host in (no request: the store is loaded on sign-in) and proposes the user's
    /// position as the spot, so a game "here" needs no map step. A spot already set (the sheet re-appeared, or the
    /// map was quicker) is kept.
    func prepare() async {
        eligibleGroups = groups.eligibleForEvents.map(\.ref)
        hasLoadedGroups = true
        guard draft.coordinate == nil else { return }
        let position = await locationService.currentLocation()
        self.position = position
        if draft.coordinate == nil { draft.coordinate = position }
        logger.debug(.location, position == nil ? "No position for the new game; the spot is set on the map"
                                                : "New game proposed at the user's position")
    }

    /// Sends the draft. A call while one is in flight is dropped; a dismissed sheet (cancellation) stays quiet; a
    /// failure goes to the popup, unless the backend turns out to have the game already (`CreateFlow`). The same
    /// `clientId` travels with every attempt, so a retry after a lost answer finds the event the backend already
    /// stored, or updates it with the latest details, instead of creating a second one.
    func submit() async {
        guard canSubmit else {
            noteHeldSubmit()
            return
        }
        isSubmitting = true
        defer { isSubmitting = false }
        draft = await places.resolve(draft)
        let created = await flow.submit(clientID: draft.clientId,
                                        details: CreateEventPayload(draft: draft),
                                        describing: { "(\($0.spotsDescription))\(Self.groupSuffix(for: $0))" },
                                        send: { try await repository.create(draft) },
                                        update: { try await repository.update(id: draft.clientId, draft) })
        if let created { await accept(created) }
    }

    /// A tap on a button drawn enabled before the draft stopped passing: the issues are published again.
    private func noteHeldSubmit() {
        guard !isSubmitting, !issues.isEmpty else { return }
        issueChecks += 1
        logger.debug(.events, "Create held: the draft no longer passes (\(issues.count) issues)")
    }

    /// The sheet dismisses on `createdEvent`; the permission prompt, when it is due, comes up over the screen behind.
    private func accept(_ event: SportEvent) async {
        noteGroupKept(by: event)
        createdEvent = event
        onCreated(event)
        await pushOptIn.offerReminders()
    }

    /// The update after a reused id carries no group (`UpdateEventPayload` has none, like Laurel's request), so a game
    /// whose first tap landed in one group stays there whatever the repeated draft named; the list shows the backend's.
    private func noteGroupKept(by event: SportEvent) {
        guard event.group?.id != draft.group?.id else { return }
        let kept = event.group?.id ?? "none", named = draft.group?.id ?? "none"
        logger.warning(.events, "Event \(event.id) stays in group \(kept); the draft named \(named)")
    }

    /// The group id for the log line; ids only, never the name.
    private static func groupSuffix(for event: SportEvent) -> String {
        event.group.map { " in group \($0.id)" } ?? ""
    }

    /// `AppConfig.Events.Creation.defaultStartOffset` ahead, rounded up to the next full hour: a round time to edit from.
    private static func defaultStart(now: Date) -> Date {
        Calendar.current.nextFullHour(after: now.addingTimeInterval(AppConfig.Events.Creation.defaultStartOffset))
    }
}

extension CreateEventViewModel: EventDraftEditing {}
