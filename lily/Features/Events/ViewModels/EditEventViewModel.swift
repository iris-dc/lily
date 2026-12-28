import Foundation
import Observation

/// The host's own game as a draft; saved once, then handed to the detail behind the sheet. Judged by the editing rules:
/// a start that moves only needs to lie ahead, one left where it is stands whatever the hour, and the spots never
/// drop below the people already in. A game that began keeps its start: the rest of it may still change, a
/// finish to the stored one or to one the backend's window takes.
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
    /// Names the spot when the host left the name out (an edit can clear it), on save.
    private let places: PlaceResolver
    private let geocoder: any GeocodingService
    private let logger: any Logging
    private let now: () -> Date
    private let onChange: @MainActor (SportEvent) -> Void
    private let gate: WriteGate
    /// Moved when a save found the draft no longer passing (a moved start that aged past its margin while the
    /// form stood open): the clock is not observed, so this makes the views read the issues again.
    private var issueChecks = 0

    init(event: SportEvent,
         repository: any EventRepository,
         geocoder: any GeocodingService,
         errorCenter: ErrorCenter,
         logger: any Logging,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay,
         now: @escaping () -> Date = { .now },
         currencyCode: String,
         onChange: @escaping @MainActor (SportEvent) -> Void) {
        self.original = event
        originalDraft = EventDraft(editing: event, currencyCode: currencyCode)
        draft = originalDraft
        self.rules = .editing(participantCount: event.participantCount, storedFinish: event.endsAt)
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
                         isExpected: { $0 == .eventLimit || $0 == .overtaken(.eventBegan) || $0.isRateLimit || $0.holdsTheStart })
    }

    /// The backend takes a start sent back as stored however close or far behind it lies, so only one that moved
    /// is held to the margin.
    var issues: [EventDraft.Issue] {
        _ = issueChecks
        let saved = savedDraft
        let issues = saved.issues(now: now(), rules: rules)
        return saved.startsAt == originalDraft.startsAt ? issues.filter { $0 != .startsAtTooSoon } : issues
    }

    var hasChanges: Bool { !savedDraft.hasSameContent(as: originalDraft) }

    /// The backend moves no start of a game that began (`EVENT_STARTED`), so the form shows it and offers no picker.
    var fixedStart: Date? { original.startsAt <= now() ? originalDraft.startsAt : nil }

    /// The draft as it is saved: the stored start once the game began, whatever a picker held before that moment.
    private var savedDraft: EventDraft {
        guard let fixedStart, draft.startsAt != fixedStart else { return draft }
        var saved = draft
        saved.startsAt = fixedStart
        return saved
    }

    var canSubmit: Bool { !isSubmitting && hasChanges && issues.isEmpty }

    var isDone: Bool { updatedEvent != nil }

    var earliestStart: Date { EventDraft.earliestStart(now: now(), rules: rules) }

    var latestTime: Date { EventDraft.latestTime(now: now()) }

    /// A game that began takes a new finish no further back than the backend takes an instant.
    var earliestFinish: Date { EventDraft.earliestFinish(now: now()) }

    var capacityRange: ClosedRange<Int> { rules.capacityRange(for: draft.playerLimit) }

    /// The group a game is hosted in cannot change, so the row shows it read-only, or not at all for a game of its own.
    var lockedGroup: EventGroupRef? { original.group }

    /// Biased to the draft's spot, else the game's stored one, so a venue name finds the one nearby.
    func placeSuggestions(for query: String) async -> [PlaceSuggestion] {
        await geocoder.suggestions(for: query, near: draft.coordinate ?? original.location.coordinate)
    }

    /// Saves the draft; a call while one is in flight is dropped. The gate repeats a `TRY_AGAIN` once (the backend
    /// pins the start it read, so another edit landing meanwhile refuses this one), keeps a dismissed sheet quiet and
    /// sends a failure to the popup. Repeating an update is harmless, so there is no outcome to second-guess. A
    /// start the backend will not move again today goes back to the stored one, which it always takes: the popup
    /// says so, and Save then carries the rest of the form.
    func submit() async {
        guard canSubmit else {
            noteHeldSubmit()
            return
        }
        isSubmitting = true
        defer { isSubmitting = false }
        await gate.run("Update of event \(original.id)") {
            draft = await places.resolve(savedDraft)
            do {
                let event = try await repository.update(id: original.id, draft)
                updatedEvent = event
                onChange(event)
                logger.info(.events, "Event \(event.id) updated (\(event.spotsDescription))")
            } catch let refusal as AppError where refusal.holdsTheStart {
                draft.startsAt = originalDraft.startsAt
                throw refusal
            }
        }
    }

    /// A tap on a button drawn enabled before the draft stopped passing: the issues are published again.
    private func noteHeldSubmit() {
        guard !isSubmitting, hasChanges, !issues.isEmpty else { return }
        issueChecks += 1
        logger.debug(.events, "Update of event \(original.id) held: the draft no longer passes (\(issues.count) issues)")
    }
}

private extension AppError {
    /// The day's moves of the event's start are used up: a state the form shows, with the start put back.
    var holdsTheStart: Bool {
        if case .startMovesSpent = self { true } else { false }
    }
}

extension EditEventViewModel: EventDraftEditing {}
