import Foundation
import Testing
@testable import lily

/// The mock holds a tournament's start and deadline and a match's time to the backend's window (a day back, 731
/// days ahead, both ends in), answering what the backend's bare `VALIDATION_FAILED` becomes on each route. An
/// instant sent back as it is stored is no new instant: an open tournament keeps its old deadline through an edit,
/// a match its old time through a re-save, and after the start nothing is asked of the stored times.
@MainActor
struct MockTournamentWindowTests {
    private static let clock = Date(timeIntervalSince1970: 1_800_000_000)
    private let identity = FakeIdentityProvider(currentUserID: "mock-apple")
    private let logger = SpyLogger()
    private let repository: MockTournamentRepository

    init() {
        let groups = MockGroupRepository(identity: identity, logger: logger, now: { Self.clock })
        repository = MockTournamentRepository(groups: groups, identity: identity, logger: logger, now: { Self.clock })
    }

    private var now: Date { Self.clock }
    private var latest: Date { now.addingTimeInterval(AppConfig.TimeWindow.backendFuture) }
    private var earliest: Date { now.addingTimeInterval(-AppConfig.TimeWindow.backendPast) }

    private func newDraft() -> TournamentDraft {
        .fixture(now: now, clientId: UUID().uuidString.lowercased())
    }

    /// An open tournament the caller organises, stored as given: what a row written before the rule may hold.
    private func seedOpen(id: String, startsAt: Date, registrationClosesAt: Date?) -> Tournament {
        let tournament = Tournament.fixture(id: id,
                                            entryCount: 0,
                                            startsAt: startsAt,
                                            registrationClosesAt: registrationClosesAt,
                                            organizerUserId: MockTournamentFixtures.callerMarker)
        repository.details[id] = .fixture(tournament: tournament, entries: [])
        return tournament
    }

    @Test func aCreateAtTheWindowsEndsIsStoredAndASecondPastEitherRefused() async throws {
        var atTheEnds = newDraft()
        atTheEnds.startsAt = latest
        atTheEnds.registrationClosesAt = earliest
        let stored = try await repository.create(atTheEnds).tournament
        #expect(stored.startsAt == latest && stored.registrationClosesAt == earliest)

        var late = newDraft()
        late.startsAt = latest.addingTimeInterval(1)
        await #expect(throws: AppError.tournamentCreationFailed) { try await repository.create(late) }
        await #expect(throws: AppError.tournamentNotFound) { try await repository.tournament(id: late.clientId) }

        var early = newDraft()
        early.registrationClosesAt = earliest.addingTimeInterval(-1)
        await #expect(throws: AppError.tournamentCreationFailed) { try await repository.create(early) }
        await #expect(throws: AppError.tournamentNotFound) { try await repository.tournament(id: early.clientId) }
    }

    /// The window reaches a day back, a start does not: one at now or behind it is refused on a create and on an
    /// open edit, as the backend's `@Future` and its edit rule refuse it.
    @Test func aStartNotAheadOfNowIsRefused() async throws {
        var draft = newDraft()
        draft.registrationClosesAt = nil
        for start in [now, now.addingTimeInterval(-.hour)] {
            draft.startsAt = start
            await #expect(throws: AppError.tournamentCreationFailed) { try await repository.create(draft) }
        }
        draft.startsAt = now.addingTimeInterval(1)
        #expect(try await repository.create(draft).tournament.startsAt == draft.startsAt)

        let open = seedOpen(id: "open", startsAt: now.addingTimeInterval(.day), registrationClosesAt: nil)
        var edit = TournamentDraft(editing: open)
        for start in [now, now.addingTimeInterval(-.hour)] {
            edit.startsAt = start
            await #expect(throws: AppError.tournamentUpdateFailed) { try await repository.update(id: open.id, edit) }
        }
        #expect(try await repository.tournament(id: open.id).tournament.startsAt == open.startsAt)
    }

    /// Registration closes before the start, never at it or after: refused on a create and on an open edit.
    @Test func aDeadlineNotBeforeTheStartIsRefused() async throws {
        var draft = newDraft()
        draft.startsAt = now.addingTimeInterval(2 * .day)
        for deadline in [draft.startsAt, draft.startsAt.addingTimeInterval(.hour)] {
            draft.registrationClosesAt = deadline
            await #expect(throws: AppError.tournamentCreationFailed) { try await repository.create(draft) }
        }
        draft.registrationClosesAt = draft.startsAt.addingTimeInterval(-1)
        #expect(try await repository.create(draft).tournament.registrationClosesAt == draft.registrationClosesAt)

        let open = seedOpen(id: "open", startsAt: now.addingTimeInterval(2 * .day), registrationClosesAt: nil)
        var edit = TournamentDraft(editing: open)
        for deadline in [open.startsAt, open.startsAt.addingTimeInterval(.hour)] {
            edit.registrationClosesAt = deadline
            await #expect(throws: AppError.tournamentUpdateFailed) { try await repository.update(id: open.id, edit) }
        }
        #expect(try await repository.tournament(id: open.id).tournament.registrationClosesAt == nil)
    }

    /// What the form accepts, the mock stores: the form's ends lie inside the backend's window.
    @Test func whatTheFormTakesTheMockStores() async throws {
        var draft = newDraft()
        draft.startsAt = TournamentDraft.latestStart(now: now)
        draft.registrationClosesAt = InstantWindow.forms.earliest(now: now)
        #expect(draft.issues(now: now).isEmpty)

        #expect(try await repository.create(draft).id == draft.clientId)
    }

    /// The organiser of a tournament whose registration closed last week still edits its place: the deadline goes
    /// back as stored and is kept. A new deadline in its place, or a new start past the window, is refused, and the
    /// tournament stays as it was.
    @Test func anOpenEditKeepsTheStoredDeadlineAndHoldsNewInstantsToTheWindow() async throws {
        let lastWeek = now.addingTimeInterval(-7 * .day)
        let tournament = seedOpen(id: "closed-last-week", startsAt: now.addingTimeInterval(.day), registrationClosesAt: lastWeek)
        var edit = TournamentDraft(editing: tournament)
        edit.locationName = "Another hall"

        let moved = try await repository.update(id: tournament.id, edit).tournament
        #expect(moved.locationName == "Another hall" && moved.registrationClosesAt == lastWeek)

        edit.registrationClosesAt = lastWeek.addingTimeInterval(.hour)
        await #expect(throws: AppError.tournamentUpdateFailed) { try await repository.update(id: tournament.id, edit) }

        edit.registrationClosesAt = lastWeek
        edit.startsAt = latest.addingTimeInterval(1)
        await #expect(throws: AppError.tournamentUpdateFailed) { try await repository.update(id: tournament.id, edit) }
        #expect(try await repository.tournament(id: tournament.id).tournament.startsAt == tournament.startsAt)

        edit.startsAt = latest
        edit.registrationClosesAt = earliest
        let atTheEnds = try await repository.update(id: tournament.id, edit).tournament
        #expect(atTheEnds.startsAt == latest && atTheEnds.registrationClosesAt == earliest)
    }

    /// A start stored past the window is not kept by an open edit: the organiser moves it in, or the edit is refused.
    @Test func anOpenEditDoesNotKeepAStoredStartPastTheWindow() async throws {
        let tournament = seedOpen(id: "far", startsAt: latest.addingTimeInterval(30 * .day), registrationClosesAt: nil)
        var edit = TournamentDraft(editing: tournament)
        edit.name = "Renamed cup"

        await #expect(throws: AppError.tournamentUpdateFailed) { try await repository.update(id: tournament.id, edit) }

        edit.startsAt = latest
        #expect(try await repository.update(id: tournament.id, edit).tournament.name == "Renamed cup")
    }

    /// After the start the stored start and deadline go back as they are, however old, and nothing asks the window.
    @Test func afterTheStartNothingIsAskedOfTheStoredTimes() async throws {
        let id = MockTournamentFixtures.tableTennisID
        let running = try await repository.tournament(id: id).tournament
        #expect(running.status == .inProgress)
        var seeded = try #require(repository.details[id])
        let old = Tournament.fixture(id: id,
                                     status: .inProgress,
                                     entryCount: running.entryCount,
                                     startsAt: now.addingTimeInterval(-40 * .day),
                                     registrationClosesAt: now.addingTimeInterval(-50 * .day),
                                     organizerUserId: MockTournamentFixtures.callerMarker)
        seeded = seeded.replacing(tournament: old)
        repository.details[id] = seeded
        var edit = TournamentDraft(editing: old)
        edit.name = "Wednesday Table Tennis"

        #expect(try await repository.update(id: id, edit).tournament.name == "Wednesday Table Tennis")
    }

    /// A deadline stored outside 2020 to 2100 is not kept by sending it back, as the backend keeps none written
    /// before its window: the edit that touches the tournament sends a new one. The range's own ends are kept.
    @Test func anOpenEditDoesNotKeepADeadlineStoredOutsideTheKeptRange() async throws {
        let before = AppConfig.TimeWindow.keptFrom.addingTimeInterval(-1)
        let old = seedOpen(id: "old-row", startsAt: now.addingTimeInterval(.day), registrationClosesAt: before)
        var edit = TournamentDraft(editing: old)
        edit.name = "Renamed cup"
        await #expect(throws: AppError.tournamentUpdateFailed) { try await repository.update(id: old.id, edit) }

        edit.registrationClosesAt = now
        #expect(try await repository.update(id: old.id, edit).tournament.registrationClosesAt == now)

        let first = AppConfig.TimeWindow.keptFrom
        let kept = seedOpen(id: "first-kept", startsAt: now.addingTimeInterval(.day), registrationClosesAt: first)
        var rename = TournamentDraft(editing: kept)
        rename.name = "Renamed cup"
        #expect(try await repository.update(id: kept.id, rename).tournament.registrationClosesAt == first)
    }

    /// The times are judged before anything is read, a replay included, as the backend judges them before any read:
    /// a create sent again once its start has left the window is refused, not answered with the stored tournament.
    @Test func theWindowIsJudgedBeforeAReplayIsAnswered() async throws {
        let clock = DateClock(now)
        let groups = MockGroupRepository(identity: identity, logger: logger, now: { clock.now })
        let repository = MockTournamentRepository(groups: groups, identity: identity, logger: logger, now: { clock.now })
        let draft = newDraft()
        let created = try await repository.create(draft)
        #expect(try await repository.create(draft).id == created.id, "a replay inside the window is answered")

        clock.advance(by: draft.startsAt.timeIntervalSince(now) + AppConfig.TimeWindow.backendPast + 1)
        await #expect(throws: AppError.tournamentCreationFailed) { try await repository.create(draft) }
    }

    /// A match's new time lies in the window; its own time sent back as stored is kept wherever it lies, so the
    /// organiser who moves a match played last week to another court keeps its time.
    @Test func aMatchTimeIsHeldToTheWindowAndTheStoredOneKept() async throws {
        let id = MockTournamentFixtures.kickersCupID
        let started = try await repository.start(id: id)
        let match = try #require(started.matches.first { !$0.isDecided })
        let venue = started.tournament.location

        func schedule(at time: Date?, in place: EventLocation? = nil) async throws -> TournamentMatch {
            try await repository.schedule(id: id, matchID: match.id, MatchSchedule(scheduledAt: time, location: place))
        }

        await #expect(throws: AppError.tournamentActionFailed) { try await schedule(at: latest.addingTimeInterval(1)) }
        await #expect(throws: AppError.tournamentActionFailed) { try await schedule(at: earliest.addingTimeInterval(-1)) }
        #expect(try await repository.tournament(id: id).match(id: match.id)?.scheduledAt == nil, "nothing was written")

        #expect(try await schedule(at: latest).scheduledAt == latest)
        #expect(try await schedule(at: earliest).scheduledAt == earliest)

        let lastWeek = now.addingTimeInterval(-7 * .day)
        let detail = try #require(repository.details[id])
        let played = try #require(detail.match(id: match.id)).scheduling(MatchSchedule(scheduledAt: lastWeek))
        repository.details[id] = detail.replacing(match: played)
        let otherCourt = EventLocation(name: "Court 2", coordinate: venue.coordinate)
        let moved = try await schedule(at: lastWeek, in: otherCourt)
        #expect(moved.scheduledAt == lastWeek && moved.location == otherCourt)
        await #expect(throws: AppError.tournamentActionFailed) { try await schedule(at: lastWeek.addingTimeInterval(60)) }

        let before = AppConfig.TimeWindow.keptFrom.addingTimeInterval(-1)
        let ancient = try #require(detail.match(id: match.id)).scheduling(MatchSchedule(scheduledAt: before))
        repository.details[id] = detail.replacing(match: ancient)
        await #expect(throws: AppError.tournamentActionFailed) { try await schedule(at: before) }
        #expect(try await schedule(at: nil).scheduledAt == nil, "a clear sends none")
    }

    /// The schedule form and the mock agree: whatever the draft lets through for a match stored three days ago is
    /// stored, and the time between the stored one and the window, which the draft holds, is the mock's refusal.
    @Test func whatTheScheduleFormTakesTheMockStores() async throws {
        let id = MockTournamentFixtures.kickersCupID
        let started = try await repository.start(id: id)
        let match = try #require(started.matches.first { !$0.isDecided })
        let threeDaysAgo = now.addingTimeInterval(-3 * .day)
        let detail = try #require(repository.details[id])
        let played = match.scheduling(MatchSchedule(scheduledAt: threeDaysAgo))
        repository.details[id] = detail.replacing(match: played)
        var draft = MatchScheduleDraft(proposal: MatchSchedule(scheduledAt: threeDaysAgo), stored: threeDaysAgo, now: now)

        func send() async throws -> TournamentMatch {
            try await repository.schedule(id: id, matchID: match.id, draft.schedule(venue: nil))
        }

        #expect(draft.isValid(now: now))
        #expect(try await send().scheduledAt == threeDaysAgo)

        draft.scheduledAt = threeDaysAgo.addingTimeInterval(.day)
        #expect(!draft.isValid(now: now))
        await #expect(throws: AppError.tournamentActionFailed) { try await send() }

        draft.scheduledAt = InstantWindow.forms.earliest(now: now)
        #expect(draft.isValid(now: now))
        #expect(try await send().scheduledAt == draft.scheduledAt)
    }
}
