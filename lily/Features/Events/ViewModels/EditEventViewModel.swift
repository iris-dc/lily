import Foundation
import Observation

/// The host's own game as a draft; saved once, then handed to the detail behind the sheet. Judged by the editing rules:
/// the start only needs to lie ahead, and the spots never drop below the people already in.
@Observable
final class EditEventViewModel {
    var draft: EventDraft
    private(set) var isSubmitting = false
    /// Set once the backend answered; the sheet dismisses when it appears.
    private(set) var updatedEvent: SportEvent?

    private let original: SportEvent
    /// The game as it is, as a draft: nothing to save until `draft` differs from it in what reaches the wire.
    private let originalDraft: EventDraft
    private let rules: EventDraft.Rules
    private let repository: any EventRepository
    /// Fills the half of the place the host left out (an edit can clear the name), on save.
    private let places: PlaceResolver
    private let geocoder: any GeocodingService
    private let logger: any Logging
    private let now: () -> Date
    private let onChange: @MainActor (SportEvent) -> Void
    private let gate: WriteGate

    init(event: SportEvent,
         repository: any EventRepository,
         geocoder: any GeocodingService = MockGeocodingService(),
         errorCenter: ErrorCenter,
         logger: any Logging,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay,
         now: @escaping () -> Date = { .now },
         currencyCode: String,
         onChange: @escaping @MainActor (SportEvent) -> Void) {
        self.original = event
        originalDraft = EventDraft(editing: event, currencyCode: currencyCode)
        draft = originalDraft
        self.rules = .editing(participantCount: event.participantCount)
        self.repository = repository
        places = PlaceResolver(geocoder: geocoder, logger: logger)
        self.geocoder = geocoder
        self.logger = logger
        self.now = now
        self.onChange = onChange
        gate = WriteGate(category: .events,
                         logger: logger,
                         tryAgainDelay: tryAgainDelay,
                         report: { errorCenter.report($0) },
                         isExpected: { $0 == .eventLimit || $0.isRateLimit })
    }

    var issues: [EventDraft.Issue] { draft.issues(now: now(), rules: rules) }

    var hasChanges: Bool { !draft.hasSameContent(as: originalDraft) }

    var canSubmit: Bool { !isSubmitting && hasChanges && issues.isEmpty }

    var isDone: Bool { updatedEvent != nil }

    var earliestStart: Date { EventDraft.earliestStart(now: now(), rules: rules) }

    var latestTime: Date { EventDraft.latestTime(now: now()) }

    var capacityRange: ClosedRange<Int> { rules.capacityRange(for: draft.playerLimit) }

    /// The group a game is hosted in cannot change, so the row shows it read-only, or not at all for a game of its own.
    var lockedGroup: EventGroupRef? { original.group }

    var showsGroupRow: Bool { lockedGroup != nil }

    /// Biased to the draft's spot, else the game's stored one, so a venue name finds the one nearby.
    func placeSuggestions(for query: String) async -> [PlaceSuggestion] {
        await geocoder.suggestions(for: query, near: draft.coordinate ?? original.location.coordinate)
    }

    /// Saves the draft; a call while one is in flight is dropped. The gate repeats a `TRY_AGAIN` once (the backend
    /// pins the start it read, so another edit landing meanwhile refuses this one), keeps a dismissed sheet quiet and
    /// sends a failure to the popup. Repeating an update is harmless, so there is no outcome to second-guess.
    func submit() async {
        guard canSubmit else { return }
        isSubmitting = true
        defer { isSubmitting = false }
        await gate.run("Update of event \(original.id)") {
            draft = try await places.resolve(draft, near: original.location.coordinate)
            let event = try await repository.update(id: original.id, draft)
            updatedEvent = event
            onChange(event)
            logger.info(.events, "Event \(event.id) updated (\(event.spotsDescription))")
        }
    }
}

extension EditEventViewModel: EventDraftEditing {}
