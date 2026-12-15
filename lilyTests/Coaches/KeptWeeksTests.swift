import Foundation
import Testing
@testable import lily

/// What a page of starts keeps of the weeks it has read and what it asks for next: the week on screen with the
/// week after it in one request where a request may ask for the days of both, the week after as the page moves,
/// nothing twice while it is fresh, and a failure marked only on a week on screen that has nothing to show.
struct KeptWeeksTests {
    private static let horizon = CoachTime.instant("2027-02-04", "10:00")
    private static let tuesdayAtFour = CoachTime.instant("2026-12-08", "16:00")

    /// The week of Monday 7 December 2026, unless another first day is named.
    private func week(_ first: String = "2026-12-07", in zone: TimeZone = CoachTime.berlin) -> WeekSpan {
        WeekSpan(first: CoachTime.day(first), zone: zone)
    }

    private func slot(_ day: String, _ time: String, free: Bool = true) -> CoachSlot {
        CoachSlot(startsAt: CoachTime.instant(day, time), free: free)
    }

    /// Where the device keeps the coach's clock, two weeks are fourteen of the coach's dates: one request.
    @Test func theWeekOnScreenBringsTheNextInOneRequest() throws {
        let shown = week()

        let read = try #require(KeptWeeks().read(showing: shown, next: shown.next, at: 0, in: CoachTime.berlin))

        #expect(read.weeks == [shown, shown.next] && !read.isAhead)
        #expect(read.from == CoachTime.day("2026-12-07") && read.days == 14)
        #expect(AppConfig.Coaches.daysPerRequestRange.contains(read.days))
    }

    /// The last week has none after it; and two weeks of a device west of the coach touch fifteen of the coach's
    /// dates, one more than a request may ask for. Either is read by itself, and the week after a week read by
    /// itself is read ahead once that one is in hand.
    @Test func aWeekIsReadByItselfWhereOneRequestCannotHoldTwo() throws {
        let shown = week()
        let last = try #require(KeptWeeks().read(showing: shown, next: nil, at: 0, in: CoachTime.berlin))
        #expect(last.weeks == [shown] && last.days == 7)

        var kept = KeptWeeks()
        let american = week("2026-12-06", in: CoachTime.newYork)
        let first = try #require(kept.read(showing: american, next: american.next, at: 0, in: CoachTime.berlin))
        #expect(first.weeks == [american] && first.from == CoachTime.day("2026-12-06") && first.days == 8 && !first.isAhead)
        #expect(kept.readAhead(of: american.next, showing: american, at: 0, in: CoachTime.berlin) == nil,
                "nothing is read ahead of a week on screen that is not read itself")

        kept.keep([], of: first, at: 0, horizon: Self.horizon)
        let ahead = try #require(kept.readAhead(of: american.next, showing: american, at: 0, in: CoachTime.berlin))
        #expect(ahead.weeks == [american.next] && ahead.from == CoachTime.day("2026-12-13") && ahead.days == 8 && ahead.isAhead)
    }

    /// Each week of an answer keeps the starts that fall in it. A week kept fresh is not asked for again, on
    /// screen or ahead; once the week read ahead is the one on screen, the week after it is read, by itself.
    @Test func aWeekKeptFreshIsNotAskedForAgainAndTheWeekAfterIsReadAsThePageMoves() throws {
        var kept = KeptWeeks()
        let shown = week()
        let first = try #require(kept.read(showing: shown, next: shown.next, at: 0, in: CoachTime.berlin))
        let answer = [slot("2026-12-08", "16:00"), slot("2026-12-15", "09:00", free: false)]
        kept.keep(answer, of: first, at: 0, horizon: Self.horizon)

        #expect(kept.read(showing: shown, next: shown.next, at: 0, in: CoachTime.berlin) == nil)
        #expect(kept.readAhead(of: shown.next, showing: shown, at: 0, in: CoachTime.berlin) == nil)
        #expect(kept.grid(of: shown)?.isFree(Self.tuesdayAtFour) == true)
        let nextTuesday = kept.grid(of: shown.next)?.cell(day: 1, row: CoachTime.time("09:00"))
        #expect(nextTuesday == .taken(startsAt: CoachTime.instant("2026-12-15", "09:00")), "each week keeps its own starts")
        #expect(kept.state(of: shown.next.next) == .loading)

        let moved = shown.next
        #expect(kept.read(showing: moved, next: moved.next, at: 0, in: CoachTime.berlin) == nil, "it was read ahead")
        let ahead = try #require(kept.readAhead(of: moved.next, showing: moved, at: 0, in: CoachTime.berlin))
        #expect(ahead.weeks == [moved.next] && ahead.from == CoachTime.day("2026-12-21") && ahead.days == 7 && ahead.isAhead)
        #expect(kept.readAhead(of: nil, showing: moved, at: 0, in: CoachTime.berlin) == nil, "the last week has none after it")
        #expect(kept.readAhead(of: moved, showing: moved, at: 0, in: CoachTime.berlin) == nil, "the week on screen is not ahead")
    }

    /// A change anywhere, and a pull to refresh, make every answer stale: the week on screen is read again, the
    /// next with it where that is stale too, and each keeps its grid meanwhile. A week behind that is read
    /// again beside a fresh next is read by itself.
    @Test func aStaleWeekIsReadAgainAndKeepsItsGridMeanwhile() throws {
        var kept = KeptWeeks()
        let shown = week()
        let first = try #require(kept.read(showing: shown, next: shown.next, at: 0, in: CoachTime.berlin))
        kept.keep([slot("2026-12-08", "16:00")], of: first, at: 0, horizon: Self.horizon)

        let again = try #require(kept.read(showing: shown, next: shown.next, at: 1, in: CoachTime.berlin))
        #expect(again.weeks == [shown, shown.next] && kept.grid(of: shown) != nil && !kept.isFresh(shown, at: 1))

        let renewed = kept.renewed()
        #expect(renewed.read(showing: shown, next: shown.next, at: 0, in: CoachTime.berlin)?.weeks == [shown, shown.next])
        #expect(renewed.state(of: shown) == kept.state(of: shown), "the grid stays up")

        let behind = shown.previous
        let alone = try #require(kept.read(showing: behind, next: shown, at: 0, in: CoachTime.berlin))
        #expect(alone.weeks == [behind] && alone.days == 7)
    }

    /// A failed read of the week on screen offers a retry where there is nothing to show, never over a grid in
    /// hand; the week asked for with it is left to its own read, and a failed read ahead marks nothing.
    @Test func onlyAWeekOnScreenWithNothingToShowOffersARetry() throws {
        var kept = KeptWeeks()
        let shown = week()
        let both = try #require(kept.read(showing: shown, next: shown.next, at: 0, in: CoachTime.berlin))
        kept.fail(both)
        #expect(kept.state(of: shown) == .failed && kept.state(of: shown.next) == .loading)
        #expect(kept.renewed().state(of: shown) == .loading, "a retry starts over")

        kept.keep([slot("2026-12-08", "16:00")], of: both, at: 0, horizon: Self.horizon)
        #expect(kept.state(of: shown) != .failed, "an answer clears the failure")
        let again = try #require(kept.read(showing: shown, next: shown.next, at: 1, in: CoachTime.berlin))
        kept.fail(again)
        #expect(kept.grid(of: shown) != nil && kept.state(of: shown) != .failed)

        let ahead = try #require(kept.readAhead(of: shown.next.next, showing: shown, at: 0, in: CoachTime.berlin))
        kept.fail(ahead)
        #expect(kept.state(of: shown.next.next) == .loading)
    }
}

/// The weeks a page of starts pages through, and the coach's dates one request for two of them asks for.
struct WeekSpanPagesTests {
    private static let now = MockCoachWorld.start

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        calendar.firstWeekday = 2
        return calendar
    }

    /// Sixty days from Sunday 6 December reach into the week of 1 February: ten weeks, the same whichever of
    /// them is on screen, each a week after the one before.
    @Test func thePagesRunFromThisWeekToTheLastTheHorizonLetsBegin() {
        let current = WeekSpan(containing: Self.now, calendar: calendar)

        let weeks = current.pageable(at: Self.now, calendar: calendar)

        #expect(weeks.count == 10 && weeks.first == current && weeks.last?.first == CoachTime.day("2027-02-01"))
        #expect(zip(weeks, weeks.dropFirst()).allSatisfy { $0.next == $1 })
        #expect(current.next.next.pageable(at: Self.now, calendar: calendar) == weeks)
        #expect(weeks.last?.hasNext(at: Self.now) == false && !current.hasPrevious(at: Self.now, calendar: calendar))
    }

    /// A week the clock has left behind while it was on screen is still one of the pages.
    @Test func theWeekOnScreenIsAlwaysOneOfThePages() {
        let behind = WeekSpan(containing: Self.now, calendar: calendar).previous

        let weeks = behind.pageable(at: Self.now, calendar: calendar)

        #expect(weeks.first == behind && weeks.count == 11)
    }

    /// One request for two weeks asks for the coach's dates from the first day of the one to the last of the
    /// other: fourteen on the coach's clock, fifteen from a device west of it.
    @Test func twoWeeksAreFourteenOfTheCoachsDatesOrFifteen() {
        let home = WeekSpan(first: CoachTime.day("2026-12-07"), zone: CoachTime.berlin)
        let both = home.query(through: home.next, in: CoachTime.berlin)
        #expect(both.from == CoachTime.day("2026-12-07") && both.days == 14)
        #expect(home.query(through: home, in: CoachTime.berlin).days == home.query(in: CoachTime.berlin).days)

        let american = WeekSpan(first: CoachTime.day("2026-12-06"), zone: CoachTime.newYork)
        let away = american.query(through: american.next, in: CoachTime.berlin)
        #expect(away.from == CoachTime.day("2026-12-06") && away.days == 15)
    }
}
