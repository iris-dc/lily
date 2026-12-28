import Foundation
import Testing
@testable import lily

/// A game's start and finish against the backend's window: the form takes them up to two years ahead and no further,
/// for a create and an edit alike, so the backend's bare 400 for a far date is never earned; the pickers offer the
/// same span and the hint says why Create or Save is off.
@MainActor
struct EventDraftWindowTests {
    nonisolated private static let now = EventDraftTests.now
    private static let latest = now.addingTimeInterval(AppConfig.TimeWindow.future)
    private static let earliestFinish = EventDraft.earliestFinish(now: now)

    private func issues(of draft: EventDraft, rules: EventDraft.Rules = .creation) -> [EventDraft.Issue] {
        draft.issues(now: Self.now, rules: rules)
    }

    @Test func theLatestTimeIsTheFormsWindowAhead() {
        #expect(EventDraft.latestTime(now: Self.now) == Self.latest)
        #expect(Self.latest == Self.now.addingTimeInterval(730 * 86_400))
        #expect(InstantWindow.backend.admits(Self.latest, now: Self.now), "what the form takes, the backend takes")
    }

    @Test func aStartMayLieExactlyTheWindowAheadAndNoFurther() {
        var draft = EventDraftTests.makeValidDraft()

        draft.startsAt = Self.latest
        #expect(issues(of: draft).isEmpty)

        draft.startsAt = Self.latest.addingTimeInterval(1)
        #expect(issues(of: draft) == [.tooFarAhead])
    }

    /// The finish is an instant the backend judges too: a start inside the window with a finish past it is refused
    /// there, so it is an issue here, once.
    @Test func aFinishPastTheWindowIsTooFarAheadAsWell() {
        var draft = EventDraftTests.makeValidDraft()
        draft.startsAt = Self.latest.addingTimeInterval(-3_600)

        draft.endsAt = Self.latest
        #expect(issues(of: draft).isEmpty)

        draft.endsAt = Self.latest.addingTimeInterval(1)
        #expect(issues(of: draft) == [.tooFarAhead])

        draft.startsAt = Self.latest.addingTimeInterval(60)
        draft.endsAt = draft.startsAt.addingTimeInterval(3_600)
        #expect(issues(of: draft) == [.tooFarAhead], "start and finish both past it: one issue")
    }

    /// "Add an end time" lands an hour after the start, and on the picker's last time when the start lies in the
    /// window's last hour, so the row shows the finish the draft holds and never one the picker cannot offer.
    @Test func anAddedFinishNeverLiesPastWhatItsPickerOffers() {
        var draft = EventDraftTests.makeValidDraft()
        draft.startsAt = Self.now.addingTimeInterval(86_400)
        #expect(added(to: draft) == draft.startsAt.addingTimeInterval(3_600))

        draft.startsAt = Self.latest.addingTimeInterval(-1_800)
        draft.endsAt = added(to: draft)
        #expect(draft.endsAt == Self.latest && issues(of: draft).isEmpty)

        draft.startsAt = Self.latest
        draft.endsAt = added(to: draft)
        #expect(draft.endsAt == draft.startsAt && offered(for: draft).contains(Self.latest))
        #expect(issues(of: draft) == [.endsBeforeStart], "no room for a finish: the hint is the finish's own")
    }

    /// The backend keeps no stored time of a game out of its rule, so an edit is judged like a create.
    @Test func anEditIsHeldToTheSameWindow() {
        let stored = SportEvent.fixture(startsAt: Self.latest.addingTimeInterval(86_400), hostUserId: "host")
        let draft = EventDraft(editing: stored, currencyCode: EventDraft.testCurrencyCode)

        #expect(issues(of: draft, rules: .editing(participantCount: 1)) == [.tooFarAhead])
    }

    /// The issue stands after the finish's own in the form's order, and the too-soon rule is what it was.
    @Test func theIssueFollowsTheFinishInTheFormsOrder() {
        var draft = EventDraftTests.makeValidDraft()
        draft.startsAt = Self.latest.addingTimeInterval(60)
        draft.endsAt = draft.startsAt
        #expect(issues(of: draft) == [.endsBeforeStart, .tooFarAhead])

        draft = EventDraftTests.makeValidDraft()
        draft.startsAt = EventDraft.earliestStart(now: Self.now).addingTimeInterval(-1)
        #expect(issues(of: draft) == [.startsAtTooSoon], "the lower limit is the lead time, as before")
    }

    /// The finish picker runs from the start to the latest time, and never backwards: a start already past the
    /// window (a game stored before the rule) leaves the start alone to pick.
    @Test func theFinishRangeRunsFromTheStartToTheLatestTime() {
        var draft = EventDraftTests.makeValidDraft()
        #expect(offered(for: draft) == draft.startsAt...Self.latest)

        draft.startsAt = Self.latest.addingTimeInterval(86_400)
        #expect(offered(for: draft) == draft.startsAt...draft.startsAt)
    }

    /// A start further back than the backend takes a new instant (a game that began) is no finish to offer: the
    /// picker begins a little inside the window, and a finish that far back is an issue unless it is the stored one.
    @Test func theFinishOfAStartLongPassedBeginsInsideTheWindow() {
        var draft = EventDraftTests.makeValidDraft()
        draft.startsAt = Self.now.addingTimeInterval(-30 * 3_600)
        let rules = EventDraft.Rules.editing(participantCount: 1, storedFinish: draft.startsAt.addingTimeInterval(3_600))

        #expect(Self.earliestFinish == Self.now.addingTimeInterval(-23 * 3_600 + 300))
        #expect(offered(for: draft) == Self.earliestFinish...Self.latest)
        #expect(added(to: draft) == Self.earliestFinish)

        draft.endsAt = rules.storedFinish
        #expect(draft.scheduleIssues(now: Self.now, rules: rules) == [.startsAtTooSoon], "the stored finish stands")
        draft.endsAt = draft.startsAt.addingTimeInterval(7_200)
        #expect(draft.scheduleIssues(now: Self.now, rules: rules) == [.startsAtTooSoon, .endsTooFarBack])
        draft.endsAt = Self.earliestFinish
        #expect(draft.scheduleIssues(now: Self.now, rules: rules) == [.startsAtTooSoon])
    }

    private func offered(for draft: EventDraft) -> ClosedRange<Date> {
        draft.finishRange(from: Self.earliestFinish, upTo: Self.latest)
    }

    private func added(to draft: EventDraft) -> Date {
        draft.proposedFinish(from: Self.earliestFinish, upTo: Self.latest)
    }

    @Test func theCreateAndTheEditOfferTheSameLatestTime() {
        let create = CreateEventHarness().viewModel
        #expect(create.latestTime == CreateEventHarness.now.addingTimeInterval(AppConfig.TimeWindow.future))
        #expect(create.earliestStart < create.latestTime)

        let logger = SpyLogger()
        let event = SportEvent.fixture(startsAt: Self.now.addingTimeInterval(3_600), hostUserId: "host")
        let edit = EditEventViewModel(event: event,
                                      repository: FakeEventRepository(),
                                      geocoder: MockGeocodingService(),
                                      errorCenter: ErrorCenter(logger: logger),
                                      logger: logger,
                                      now: { Self.now },
                                      currencyCode: EventDraft.testCurrencyCode,
                                      onChange: { _ in })
        #expect(edit.latestTime == Self.latest && edit.earliestStart < edit.latestTime)
        edit.draft.startsAt = Self.latest.addingTimeInterval(60)
        #expect(edit.issues == [.tooFarAhead] && !edit.canSubmit)
    }

    /// The hint names the years from the config, and the wizard's when step owns the issue.
    @Test func theHintNamesTheYearsAndTheWhenStepOwnsIt() {
        #expect(AppBranding.Events.Create.message(for: .tooFarAhead) == "Pick a time within the next 2 years")
        #expect(AppBranding.Events.Create.message(for: .tooFarAhead)
                    == AppBranding.Forms.tooFarAhead(years: AppConfig.TimeWindow.futureYears))
        #expect(CreationSteps.eventStep(owning: .tooFarAhead) == .when)
    }
}
