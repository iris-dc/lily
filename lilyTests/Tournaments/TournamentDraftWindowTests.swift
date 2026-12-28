import Foundation
import Testing
@testable import lily

/// A tournament's start and registration deadline against the backend's window: the start up to two years ahead, a
/// new deadline no further back than the forms take one, and the stored deadline kept wherever it lies, as the
/// backend keeps an instant sent back as it is stored.
@MainActor
struct TournamentDraftWindowTests {
    nonisolated private static let now = TournamentHarness.now
    private static let latest = now.addingTimeInterval(AppConfig.TimeWindow.future)
    private static let earliestDeadline = now.addingTimeInterval(-AppConfig.TimeWindow.past)
    /// The first deadline the picker offers: a little inside the earliest the draft takes.
    private static let firstOffered = earliestDeadline.addingTimeInterval(AppConfig.TimeWindow.pickerMargin)
    private let harness = TournamentHarness()

    private func issues(of draft: TournamentDraft, rules: TournamentDraft.Rules = .creation) -> [TournamentDraft.Issue] {
        draft.issues(now: Self.now, rules: rules)
    }

    @Test func aStartMayLieExactlyTheWindowAheadAndNoFurther() {
        var draft = TournamentDraft.fixture(now: Self.now)
        #expect(TournamentDraft.latestStart(now: Self.now) == Self.latest)

        draft.startsAt = Self.latest
        #expect(issues(of: draft).isEmpty)

        draft.startsAt = Self.latest.addingTimeInterval(1)
        #expect(issues(of: draft) == [.startsAtTooFar])
        #expect(issues(of: draft, rules: .editing(entryCount: 0)) == [.startsAtTooFar], "an edit holds a new start too")
    }

    /// A start stored past the two years is no new instant when an edit sends it back: the backend keeps it, so
    /// the form does. One stored outside 2020 to 2100 is kept by neither.
    @Test func theStoredStartIsKeptPastTheWindowAndNotOutsideTheKeptRange() {
        let far = Self.latest.addingTimeInterval(30 * 86_400)
        var draft = TournamentDraft(editing: .fixture(entryCount: 0, startsAt: far))
        draft.name = "Renamed cup"
        let rules = TournamentDraft.Rules.editing(entryCount: 0, storedStart: far)

        #expect(issues(of: draft, rules: rules).isEmpty)
        draft.startsAt = far.addingTimeInterval(86_400)
        #expect(issues(of: draft, rules: rules) == [.startsAtTooFar], "moved, it is judged")

        let after = AppConfig.TimeWindow.keptUntil.addingTimeInterval(1)
        let ancient = TournamentDraft(editing: .fixture(entryCount: 0, startsAt: after))
        #expect(issues(of: ancient, rules: .editing(entryCount: 0, storedStart: after)) == [.startsAtTooFar])
    }

    /// A deadline may lie in the past, as far as the forms' window reaches back; a second further is too early.
    @Test func aNewDeadlineMayLieAsFarBackAsTheWindowReaches() {
        var draft = TournamentDraft.fixture(now: Self.now)

        draft.registrationClosesAt = Self.earliestDeadline
        #expect(issues(of: draft).isEmpty)
        #expect(InstantWindow.backend.admits(Self.earliestDeadline, now: Self.now), "what the form takes, the backend takes")

        draft.registrationClosesAt = Self.earliestDeadline.addingTimeInterval(-1)
        #expect(issues(of: draft) == [.registrationClosesTooEarly])
    }

    /// The organiser of a tournament whose registration closed last week still edits its place: the stored deadline
    /// is no new instant. Moved, it is one, and is judged; cleared, there is nothing to judge.
    @Test func theStoredDeadlineIsKeptWhereverItLies() {
        let lastWeek = Self.now.addingTimeInterval(-7 * 86_400)
        let tournament = Tournament.fixture(entryCount: 2,
                                            startsAt: Self.now.addingTimeInterval(86_400),
                                            registrationClosesAt: lastWeek)
        let rules = TournamentDraft.Rules.editing(entryCount: 2, storedDeadline: lastWeek)
        var draft = TournamentDraft(editing: tournament)
        draft.locationName = "Another hall"

        #expect(issues(of: draft, rules: rules).isEmpty)
        #expect(rules.keeps(lastWeek) && rules.keeps(lastWeek.addingTimeInterval(0.4)))
        #expect(!rules.keeps(lastWeek.addingTimeInterval(1)))
        #expect(issues(of: draft, rules: .editing(entryCount: 2)) == [.registrationClosesTooEarly],
                "nothing stored, nothing kept")

        draft.registrationClosesAt = lastWeek.addingTimeInterval(3_600)
        #expect(issues(of: draft, rules: rules) == [.registrationClosesTooEarly], "a new instant in its place is judged")

        draft.registrationClosesAt = nil
        #expect(issues(of: draft, rules: rules).isEmpty)
    }

    /// A deadline stored outside 2020 to 2100 was written before the window: the backend does not keep it, so the
    /// form asks for a new one instead of sending it back to a bare 400.
    @Test func aStoredDeadlineOutsideTheKeptRangeIsNotKept() {
        let before = AppConfig.TimeWindow.keptFrom.addingTimeInterval(-1)
        let tournament = Tournament.fixture(entryCount: 2,
                                            startsAt: Self.now.addingTimeInterval(86_400),
                                            registrationClosesAt: before)
        let rules = TournamentDraft.Rules.editing(entryCount: 2, storedDeadline: before)

        #expect(!rules.keeps(before))
        #expect(issues(of: TournamentDraft(editing: tournament), rules: rules) == [.registrationClosesTooEarly])
        #expect(TournamentDraft.Rules.editing(entryCount: 2, storedDeadline: AppConfig.TimeWindow.keptFrom)
            .keeps(AppConfig.TimeWindow.keptFrom))
    }

    /// The first time the deadline's picker offers is one the draft takes, also when the check reads the clock a
    /// few minutes after the picker did and the wheels answered the minute before the bound.
    @Test func theFirstDeadlineThePickerOffersIsTaken() {
        var draft = TournamentDraft.fixture(now: Self.now)
        let first = draft.deadlineRange(now: Self.now, rules: .creation).lowerBound
        #expect(first == Self.firstOffered)

        draft.registrationClosesAt = first.addingTimeInterval(-59)
        #expect(draft.issues(now: Self.now.addingTimeInterval(240)).isEmpty)
    }

    /// Once the tournament started nothing of the schedule is judged: the stored times go back as they are.
    @Test func aLockedEditJudgesNeitherEndOfTheWindow() {
        let started = Tournament.fixture(status: .inProgress,
                                         entryCount: 4,
                                         startsAt: Self.latest.addingTimeInterval(86_400),
                                         registrationClosesAt: Self.now.addingTimeInterval(-30 * 86_400))
        let draft = TournamentDraft(editing: started)

        #expect(issues(of: draft, rules: .editing(entryCount: 4, isLocked: true)).isEmpty)
    }

    @Test func theScheduleIssuesComeInTheFormsOrder() {
        var draft = TournamentDraft.fixture(now: Self.now)
        draft.startsAt = Self.latest.addingTimeInterval(60)
        draft.registrationClosesAt = Self.earliestDeadline.addingTimeInterval(-60)
        #expect(issues(of: draft) == [.startsAtTooFar, .registrationClosesTooEarly])

        draft.startsAt = Self.now.addingTimeInterval(-2 * 86_400)
        draft.registrationClosesAt = draft.startsAt
        #expect(issues(of: draft) == [.startsAtTooSoon, .registrationClosesAfterStart, .registrationClosesTooEarly])
    }

    /// The deadline picker ends at the start and begins where a new deadline may; a stored deadline or a start that
    /// lie before that pull the beginning back, so the range is never empty and a stored value always shows.
    @Test func theDeadlineRangeEndsAtTheStartAndNeverRunsBackwards() {
        var draft = TournamentDraft.fixture(now: Self.now)
        #expect(draft.deadlineRange(now: Self.now, rules: .creation) == Self.firstOffered...draft.startsAt)

        let lastWeek = Self.now.addingTimeInterval(-7 * 86_400)
        let editing = TournamentDraft.Rules.editing(entryCount: 0, storedDeadline: lastWeek)
        #expect(draft.deadlineRange(now: Self.now, rules: editing) == lastWeek...draft.startsAt)

        draft.startsAt = Self.now.addingTimeInterval(-3 * 86_400)
        #expect(draft.deadlineRange(now: Self.now, rules: .creation) == draft.startsAt...draft.startsAt)
        #expect(draft.deadlineRange(now: Self.now, rules: editing) == lastWeek...draft.startsAt)
    }

    @Test func theCreateFormOffersTheWindow() {
        let viewModel = harness.makeCreateViewModel()

        #expect(viewModel.latestStart == Self.latest && viewModel.earliestStart < viewModel.latestStart)
        #expect(viewModel.deadlineRange == Self.firstOffered...viewModel.draft.startsAt)
        viewModel.draft.startsAt = Self.latest.addingTimeInterval(1)
        #expect(viewModel.issues.contains(.startsAtTooFar) && !viewModel.canSubmit)
    }

    /// The edit form keeps the tournament's own deadline: a rename with a deadline a week back saves, and the
    /// picker's range reaches back to it.
    @Test func theEditFormKeepsTheTournamentsOwnDeadline() async {
        let lastWeek = Self.now.addingTimeInterval(-7 * 86_400)
        let tournament = Tournament.fixture(entryCount: 2,
                                            startsAt: Self.now.addingTimeInterval(86_400),
                                            registrationClosesAt: lastWeek,
                                            organizerUserId: TestFixtures.user.id)
        harness.repository.details[tournament.id] = .fixture(tournament: tournament)
        let viewModel = harness.makeEditViewModel(for: tournament)
        #expect(viewModel.latestStart == Self.latest)
        #expect(viewModel.deadlineRange == lastWeek...tournament.startsAt)

        viewModel.draft.name = "Renamed"
        #expect(viewModel.issues.isEmpty && viewModel.canSubmit)

        viewModel.draft.registrationClosesAt = lastWeek.addingTimeInterval(3_600)
        #expect(viewModel.issues == [.registrationClosesTooEarly] && !viewModel.canSubmit)
    }

    /// The edit form keeps the tournament's own start: an open tournament whose planned start passed ten minutes
    /// ago saves a new description with the start as stored, and a start moved behind now holds Save off.
    @Test func theEditFormKeepsTheTournamentsOwnStart() async {
        let stored = Self.now.addingTimeInterval(-10 * 60)
        let tournament = Tournament.fixture(entryCount: 2, startsAt: stored, organizerUserId: TestFixtures.user.id)
        harness.repository.details[tournament.id] = .fixture(tournament: tournament)
        let viewModel = harness.makeEditViewModel(for: tournament)

        viewModel.draft.description = "Court 3, behind the hall"
        #expect(viewModel.issues.isEmpty && viewModel.canSubmit && !viewModel.isLocked)
        await viewModel.submit()
        #expect(harness.repository.updatedDrafts.map(\.draft.startsAt) == [stored] && viewModel.isDone)

        let moved = harness.makeEditViewModel(for: tournament)
        moved.draft.startsAt = stored.addingTimeInterval(60)
        #expect(moved.issues == [.startsAtTooSoon] && !moved.canSubmit)
    }

    @Test func theHintsNameTheLimitAndTheScheduleStepOwnsBoth() {
        let copy = AppBranding.Tournaments.Create.self
        #expect(copy.message(for: .startsAtTooFar, format: .roundRobin) == "Pick a time within the next 2 years")
        #expect(copy.message(for: .startsAtTooFar, format: .roundRobin)
                    == AppBranding.Forms.tooFarAhead(years: AppConfig.TimeWindow.futureYears))
        #expect(copy.message(for: .registrationClosesTooEarly, format: .roundRobin) == "Registration can't close that far back")
        #expect(CreationSteps.tournamentStep(owning: .startsAtTooFar) == .schedule)
        #expect(CreationSteps.tournamentStep(owning: .registrationClosesTooEarly) == .schedule)
    }
}
