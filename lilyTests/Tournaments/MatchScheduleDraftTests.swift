import Foundation
import Testing
@testable import lily

/// The organiser's schedule form, as `MatchScheduleDraft` holds it: what it opens with, what it sends, and what keeps
/// Save disabled: a place name over the limit, and a time the backend would refuse (it takes the match's own time
/// unchanged, or one inside its window).
struct MatchScheduleDraftTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let venue = AppConfig.Location.mockCenter
    private let spot = Coordinate(latitude: 52.49, longitude: 13.43)
    private var windowEnd: Date { now.addingTimeInterval(AppConfig.TimeWindow.future) }
    private var windowStart: Date { now.addingTimeInterval(-AppConfig.TimeWindow.past) }

    /// A match stored with `time`, opened as the form opens it.
    private func opened(storedAt time: Date?) -> MatchScheduleDraft {
        MatchScheduleDraft(proposal: MatchSchedule(scheduledAt: time), stored: time, now: now)
    }

    @Test func itOpensOnTheProposalAndSendsTheNamedPlaceAtTheSpotOrTheVenue() {
        let pitch = EventLocation(name: "Pitch 2", coordinate: spot)
        let proposal = MatchSchedule(scheduledAt: now.addingTimeInterval(3_600), location: pitch)
        var draft = MatchScheduleDraft(proposal: proposal, stored: nil, now: now)
        #expect(draft.scheduledAt == proposal.scheduledAt && draft.locationName == "Pitch 2" && draft.coordinate == spot)
        #expect(draft.earliest == now && draft.isValid(now: now))
        #expect(draft.schedule(venue: venue) == proposal)

        draft.coordinate = nil
        draft.locationName = "  Table two  "
        #expect(draft.location(venue: venue) == EventLocation(name: "Table two", coordinate: venue), "trimmed, at the venue")
        #expect(draft.location(venue: nil) == nil, "a name without any spot sends no place")

        draft.locationName = "   "
        #expect(draft.schedule(venue: venue) == MatchSchedule(scheduledAt: proposal.scheduledAt), "an empty name: the time alone")
    }

    @Test func aPastScheduleStaysWithinThePickerAndAnEmptyProposalStartsNow() {
        let past = now.addingTimeInterval(-7_200)
        let draft = opened(storedAt: past)
        #expect(draft.earliest == past && draft.scheduledAt == past && draft.locationName.isEmpty && draft.coordinate == nil)

        let fresh = opened(storedAt: nil)
        #expect(fresh.scheduledAt == now && fresh.earliest == now && fresh.location(venue: venue) == nil)
    }

    /// The picker ends where the backend takes a new time no more: two years ahead for a match without a time, and
    /// at the match's own later time when it holds one, which goes back as stored.
    @Test func thePickerEndsAtTheWindowOrTheMatchsOwnLaterTime() {
        let fresh = opened(storedAt: nil)
        #expect(fresh.latest == windowEnd && fresh.earliest < fresh.latest)

        let far = windowEnd.addingTimeInterval(86_400)
        let stored = opened(storedAt: far)
        #expect(stored.latest == far && stored.scheduledAt == far && stored.isValid(now: now), "sent back as stored, it is kept")
    }

    /// A time the form proposes is a new instant, so it never lies past the window; the match's own time is kept.
    @Test func aProposedTimeNeverLiesPastTheWindow() {
        let match = TournamentMatch(id: "r01p001", tournamentId: "t", round: 1, position: 1, entryAId: "e1", entryBId: "e2")
        let beyond = Tournament.fixture(id: "t", status: .inProgress, startsAt: windowEnd.addingTimeInterval(86_400))

        #expect(MatchSchedule.proposal(for: match, in: beyond, now: now).scheduledAt == windowEnd)

        let timed = match.scheduling(MatchSchedule(scheduledAt: windowEnd.addingTimeInterval(3_600)))
        #expect(MatchSchedule.proposal(for: timed, in: beyond, now: now).scheduledAt == timed.scheduledAt)
    }

    /// A match without a time is held to the window at both ends: the picker's whole-minute wheels may answer
    /// seconds before "now", which the window's day back covers, and nothing past two years leaves the form.
    @Test func aFreshMatchTakesAnyTimeInTheWindow() {
        var draft = opened(storedAt: nil)
        draft.scheduledAt = draft.latest
        #expect(draft.isValid(now: now) && draft.timeIssue(now: now) == nil)
        draft.scheduledAt = draft.latest.addingTimeInterval(1)
        #expect(!draft.isValid(now: now) && draft.timeIssue(now: now) == .tooFarAhead)
        draft.scheduledAt = draft.earliest.addingTimeInterval(-59)
        #expect(draft.isValid(now: now))
        draft.scheduledAt = windowStart
        #expect(draft.isValid(now: now))
        draft.scheduledAt = windowStart.addingTimeInterval(-1)
        #expect(!draft.isValid(now: now) && draft.timeIssue(now: now) == .tooFarBack)
    }

    /// A match scheduled three days ago: the picker reaches back to it, and offers the times between it and the
    /// window with it. The backend takes none of those, so Save is held and the form says why; the stored time
    /// itself and any time in the window go.
    @Test func aTimeBetweenAPastStoredTimeAndTheWindowHoldsTheSend() {
        let threeDaysAgo = now.addingTimeInterval(-3 * 86_400)
        var draft = opened(storedAt: threeDaysAgo)
        #expect(draft.earliest == threeDaysAgo && draft.isValid(now: now), "as stored, it is kept")

        draft.scheduledAt = threeDaysAgo.addingTimeInterval(86_400)
        #expect(!draft.isValid(now: now) && draft.timeIssue(now: now) == .tooFarBack, "two days ago is a new time")
        draft.scheduledAt = threeDaysAgo.addingTimeInterval(60)
        #expect(draft.timeIssue(now: now) == .tooFarBack)

        draft.scheduledAt = windowStart
        #expect(draft.isValid(now: now))
        draft.scheduledAt = threeDaysAgo.addingTimeInterval(0.4)
        #expect(draft.isValid(now: now), "back on the stored second")
    }

    /// The far side: a time stored past the window, moved to another time past it.
    @Test func aTimeBetweenTheWindowAndALaterStoredTimeHoldsTheSend() {
        let far = windowEnd.addingTimeInterval(30 * 86_400)
        var draft = opened(storedAt: far)
        #expect(draft.latest == far && draft.isValid(now: now))

        draft.scheduledAt = far.addingTimeInterval(-86_400)
        #expect(!draft.isValid(now: now) && draft.timeIssue(now: now) == .tooFarAhead)
        draft.scheduledAt = windowEnd
        #expect(draft.isValid(now: now))
    }

    /// A time stored outside 2020 to 2100 was written before the window and is not kept: the form asks for a new one.
    @Test func aStoredTimeOutsideTheKeptRangeIsNotKept() {
        let before = AppConfig.TimeWindow.keptFrom.addingTimeInterval(-60)
        #expect(opened(storedAt: before).timeIssue(now: now) == .tooFarBack)
        let after = AppConfig.TimeWindow.keptUntil.addingTimeInterval(60)
        #expect(opened(storedAt: after).timeIssue(now: now) == .tooFarAhead)
    }

    /// The window is read from the clock the check is given, not the one the form opened on.
    @Test func theWindowMovesWithTheClock() {
        var draft = opened(storedAt: nil)
        draft.scheduledAt = windowStart
        #expect(draft.isValid(now: now) && !draft.isValid(now: now.addingTimeInterval(60)))
    }

    /// What the form takes, the mock (which answers by the backend's window) takes: no time that passes the draft
    /// earns the refusal.
    @Test func whatTheDraftTakesTheBackendsWindowTakes() {
        let threeDaysAgo = now.addingTimeInterval(-3 * 86_400)
        for time in [windowStart, now, windowEnd, threeDaysAgo] {
            var draft = opened(storedAt: threeDaysAgo)
            draft.scheduledAt = time
            #expect(draft.isValid(now: now))
            #expect(InstantWindow.backend.admits(time, keeping: threeDaysAgo, now: now))
        }
    }

    /// Each hint names its limit and what to do, the back one as the far one does.
    @Test func theHintsNameTheLimitAndWhatToDo() {
        let copy = AppBranding.Tournaments.Schedule.self
        #expect(copy.message(for: .tooFarBack) == "Pick a time no more than 23 hours back")
        #expect(copy.message(for: .tooFarAhead) == "Pick a time within the next 2 years")
        #expect(copy.message(for: .tooFarAhead) == AppBranding.Forms.tooFarAhead(years: AppConfig.TimeWindow.futureYears))
        #expect(AppConfig.TimeWindow.past == TimeInterval(AppConfig.TimeWindow.pastHours) * .hour)
    }

    /// The hours are counted in every language: 23 takes the form for a few where a language has one. The
    /// French says an age, "il y a 23 heures": "à 23 heures" alone is how it writes eleven at night.
    @Test(arguments: [(AppLanguage.russian, "23 часа назад"), (.ukrainian, "23 години тому"),
                      (.polish, "23 godziny temu"), (.spanish, "23 horas"), (.french, "il y a 23 heures"),
                      (.portuguese, "23 horas")])
    func theBackHintCountsItsHoursInEveryLanguage(language: AppLanguage, counted: String) {
        let context = AppLocale.Context(language: language, current: { Locale(identifier: "en_US") })
        let hint = AppLocale.$scoped.withValue(context) { AppBranding.Tournaments.Schedule.message(for: .tooFarBack) }
        #expect(hint.contains(counted), "\(hint)")
    }

    @Test func aPlaceNameOverTheLimitHoldsTheSend() {
        var draft = opened(storedAt: nil)
        draft.locationName = String(repeating: "x", count: AppConfig.Events.Creation.locationNameMaxLength + 1)
        #expect(!draft.isValid(now: now))
        draft.locationName = String(repeating: "x", count: AppConfig.Events.Creation.locationNameMaxLength)
        #expect(draft.isValid(now: now))
    }
}
