import Foundation
import Testing
@testable import lily

/// The coach's bookings as the Coaching pane sections them at one moment on one calendar (the requests, today as a
/// line of hours, this week and later), where the sections turn as the clock moves, and what a card says about
/// the client and the offer.
@MainActor
struct CoachingAgendaTests {
    /// Tuesday 8 December 2026, noon in Berlin: the week runs from Monday the 7th to Sunday the 13th.
    nonisolated private static let now = CoachTime.instant("2026-12-08", "12:00")
    private static let own = Coach.fixture(id: TestFixtures.user.id)

    private static func calendar(firstWeekday: Int = 2, zone: TimeZone = CoachTime.berlin) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        calendar.firstWeekday = firstWeekday
        return calendar
    }

    /// A confirmed hour with a coach who lives in `zone`, named by that zone's wall clock.
    private func session(_ id: String, _ day: String, _ time: String, coachIn zone: TimeZone) -> Booking {
        Booking.fixture(id: id,
                        coach: .fixture(id: TestFixtures.user.id, timeZone: zone.identifier),
                        bookerId: "u-piotr",
                        bookerName: "Piotr",
                        startsAt: CoachTime.instant(day, time, in: zone))
            .approving(at: Self.now - 7 * .day)
    }

    /// An hour's lesson with the caller's coach, asked for by Piotr: waiting, or approved the day before.
    private func booking(_ id: String, _ day: String, _ time: String, approved: Bool = false) -> Booking {
        let request = Booking.fixture(id: id,
                                      coach: Self.own,
                                      bookerId: "u-piotr",
                                      bookerName: "Piotr",
                                      startsAt: CoachTime.instant(day, time))
        return approved ? request.approving(at: Self.now - .day) : request
    }

    /// The bookings, in the backend's order by start, as the pane lays them out on a Berlin calendar: at noon on
    /// Tuesday unless the test names another moment.
    private func layOut(_ bookings: [Booking], at moment: Date = Self.now, firstWeekday: Int = 2) -> CoachingAgenda {
        CoachingAgenda(bookings: bookings, now: moment, calendar: Self.calendar(firstWeekday: firstWeekday))
    }

    /// The line a request's card says of its client, once the coach's read told how often they met.
    private func clientLine(together: Int?, locale: String = "en_GB") -> String {
        let format = SessionTimeFormat(locale: Locale(identifier: locale), calendar: Self.calendar())
        return booking("request", "2026-12-08", "18:00")
            .read(by: .coach, now: Self.now, sessionsTogether: together)
            .clientLine(format: format)
    }

    /// A request is one to answer until its start; what was answered, withdrawn or missed is none.
    @Test func requestsAreTheOnesStillToAnswerNearestFirst() {
        let missed = booking("missed", "2026-12-08", "11:00")
        let soon = booking("soon", "2026-12-08", "18:00")
        let declined = booking("declined", "2026-12-09", "17:00").declining(at: Self.now)
        let withdrawn = booking("withdrawn", "2026-12-10", "17:00").cancelling(by: .booker)
        let nextWeek = booking("next-week", "2026-12-17", "17:00")

        let agenda = layOut([missed, soon, declined, withdrawn, nextWeek])

        #expect(agenda.requests == [soon, nextWeek], "whichever week they are in")
        #expect(agenda.today.isEmpty && agenda.thisWeek.isEmpty && agenda.later.isEmpty, "a request is no session")
        #expect(agenda.sessionsThisWeek == 0)
    }

    /// A session of another day stands under its week; a finished one leaves the lists and keeps its place in the
    /// week's count.
    @Test func confirmedSessionsSplitIntoThisWeekAndLater() {
        let lastWeek = booking("last-week", "2026-12-01", "18:00", approved: true)
        let finished = booking("finished", "2026-12-07", "10:00", approved: true)
        let wednesday = booking("wednesday", "2026-12-09", "11:30", approved: true)
        let sunday = booking("sunday", "2026-12-13", "20:00", approved: true)
        let nextMonday = booking("next-monday", "2026-12-14", "00:00", approved: true)

        let agenda = layOut([lastWeek, finished, wednesday, sunday, nextMonday])

        #expect(agenda.thisWeek == [wednesday, sunday] && agenda.later == [nextMonday])
        #expect(agenda.requests.isEmpty && agenda.today.isEmpty)
        #expect(agenda.sessionsThisWeek == 3, "the finished one of this week counts, last week's does not")
    }

    /// The sessions' cards are keyed by which booking stands in which section: a cancel takes one out of its
    /// week, which is a change; an approval brings one in.
    @Test func theCardsChangeWhenASessionLeavesOrJoinsASection() {
        let finished = booking("finished", "2026-12-07", "10:00", approved: true)
        let today = booking("today", "2026-12-08", "18:00", approved: true)
        let wednesday = booking("wednesday", "2026-12-09", "11:30", approved: true)
        let nextMonday = booking("next-monday", "2026-12-14", "09:00", approved: true)
        let request = booking("request", "2026-12-10", "17:00")
        let agenda = layOut([finished, today, wednesday, request, nextMonday])
        #expect(agenda.cards == [["today"], ["wednesday"], ["next-monday"], ["finished"]])

        let cancelled = layOut([finished, today, wednesday.cancelling(by: .coach), request, nextMonday])
        #expect(cancelled.cards == [["today"], [], ["next-monday"], ["finished"]])
        let approved = layOut([finished, today, wednesday, request.approving(at: Self.now), nextMonday])
        #expect(approved.cards == [["today"], ["wednesday", "request"], ["next-monday"], ["finished"]])
    }

    /// Today is a line of hours: the day's confirmed sessions by start, the ones that are over marked, and none
    /// of them once more under "This week". A session that began yesterday and one that begins at midnight are
    /// not today's, and a request is no session.
    @Test func todayHoldsTheDaysConfirmedSessionsInOrderAndMarksTheOnesThatAreOver() {
        let lastNight = booking("last-night", "2026-12-07", "23:30", approved: true)
        let morning = booking("morning", "2026-12-08", "08:00", approved: true)
        let running = booking("running", "2026-12-08", "11:30", approved: true)
        let asked = booking("asked", "2026-12-08", "17:00")
        let evening = booking("evening", "2026-12-08", "18:00", approved: true)
        let late = booking("late", "2026-12-08", "23:30", approved: true)
        let midnight = booking("midnight", "2026-12-09", "00:00", approved: true)

        let agenda = layOut([lastNight, morning, running, asked, evening, late, midnight])

        #expect(agenda.today.map(\.booking) == [morning, running, evening, late])
        #expect(agenda.today.map(\.hasEnded) == [true, false, false, false], "one under way is not over")
        #expect(agenda.thisWeek == [midnight] && agenda.later.isEmpty, "today's stand in Today alone")
        #expect(agenda.requests == [asked] && agenda.sessionsThisWeek == 6)
        #expect(agenda.today.first?.facts == "Piotr · Private lesson · Tennis Club Tiergarten")
    }

    /// A session is over from the instant it ends, and a request can be answered until the instant it starts:
    /// the second before, each still stands as it did.
    @Test func aSessionIsOverFromItsEndAndARequestGoneFromItsStart() {
        let lesson = booking("lesson", "2026-12-08", "13:00", approved: true)
        let asked = booking("asked", "2026-12-08", "18:00")
        let ends = CoachTime.instant("2026-12-08", "14:00")
        let starts = CoachTime.instant("2026-12-08", "18:00")

        let underWay = layOut([lesson, asked], at: ends - 1)
        let over = layOut([lesson, asked], at: ends)
        #expect(underWay.today.map(\.hasEnded) == [false] && over.today.map(\.hasEnded) == [true])
        #expect(over.today.map(\.booking) == [lesson] && over.sessionsThisWeek == 1, "over, and still the day's")

        #expect(layOut([lesson, asked], at: starts - 1).requests == [asked])
        #expect(layOut([lesson, asked], at: starts).requests.isEmpty, "a start that passed takes no answer")
    }

    /// At midnight today is another day: yesterday's sessions leave the line, the new day's come out of "This
    /// week", and the week's count stays.
    @Test func atMidnightTodayIsAnotherDay() {
        let evening = booking("evening", "2026-12-08", "20:00", approved: true)
        let late = booking("late", "2026-12-08", "23:30", approved: true)
        let morning = booking("morning", "2026-12-09", "09:00", approved: true)
        let midnight = CoachTime.instant("2026-12-09", "00:00")

        let before = layOut([evening, late, morning], at: midnight - 1)
        #expect(before.today.map(\.booking) == [evening, late] && before.today.map(\.hasEnded) == [true, false])
        #expect(before.thisWeek == [morning])

        let after = layOut([evening, late, morning], at: midnight)
        #expect(after.today.map(\.booking) == [morning] && after.today.map(\.hasEnded) == [false])
        #expect(after.thisWeek == [late], "one that runs past midnight is still ahead, under its own day")
        #expect(before.sessionsThisWeek == 3 && after.sessionsThisWeek == 3)

        #expect(layOut([evening, late, morning], at: midnight + 30 * .minute).thisWeek.isEmpty, "until it ends")
    }

    /// When the week turns, "Later" becomes "This week" and the count starts again.
    @Test func whenTheWeekTurnsLaterIsThisWeek() {
        let sunday = booking("sunday", "2026-12-13", "20:00", approved: true)
        let tuesday = booking("tuesday", "2026-12-15", "18:00", approved: true)
        let monday = CoachTime.instant("2026-12-14", "00:00")

        let lastSecond = layOut([sunday, tuesday], at: monday - 1)
        #expect(lastSecond.today.map(\.booking) == [sunday] && lastSecond.later == [tuesday])
        #expect(lastSecond.thisWeek.isEmpty && lastSecond.sessionsThisWeek == 1)

        let firstSecond = layOut([sunday, tuesday], at: monday)
        #expect(firstSecond.today.isEmpty && firstSecond.thisWeek == [tuesday] && firstSecond.later.isEmpty)
        #expect(firstSecond.sessionsThisWeek == 1, "Tuesday's, and no longer Sunday's")
    }

    /// A day whose sessions are all over keeps them on its line and in the week's count, with nothing ahead.
    @Test func aDayWhoseSessionsAreOverHasNoneAhead() {
        let agenda = layOut([booking("morning", "2026-12-08", "08:00", approved: true)])

        #expect(agenda.today.map(\.hasEnded) == [true] && agenda.sessionsThisWeek == 1)
        #expect(agenda.thisWeek.isEmpty && agenda.later.isEmpty)
    }

    /// The day is the calendar's. On a New York coach's clock it is Monday evening while a clock in Berlin shows
    /// Tuesday already: the coach's Monday sessions are today's, Tuesday's are not yet.
    @Test func todayIsTheDayOnTheCalendarsClock() {
        let now = CoachTime.instant("2026-12-07", "21:00", in: CoachTime.newYork)
        let earlier = session("earlier", "2026-12-07", "10:00", coachIn: CoachTime.newYork)
        let tonight = session("tonight", "2026-12-07", "22:00", coachIn: CoachTime.newYork)
        let tomorrow = session("tomorrow", "2026-12-08", "09:00", coachIn: CoachTime.newYork)
        let bookings = [earlier, tonight, tomorrow]

        let agenda = CoachingAgenda(bookings: bookings, now: now, calendar: Self.calendar(zone: CoachTime.newYork))

        #expect(CoachTime.wallClock(tonight.startsAt) == "04:00", "Tuesday morning on a clock in Berlin")
        #expect(agenda.today.map(\.booking) == [earlier, tonight] && agenda.today.map(\.hasEnded) == [true, false])
        #expect(agenda.thisWeek == [tomorrow] && agenda.sessionsThisWeek == 3)
        #expect(layOut(bookings, at: now).today.map(\.booking) == [tonight, tomorrow], "another day on a clock in Berlin")
    }

    /// The day and the week go by one calendar, so they never disagree. Sunday evening in New York is Monday
    /// morning for a coach in Berlin: on the coach's clock Monday's session is today's and the new week's first;
    /// on a New York clock it is neither today's nor this week's, and stands under "Later".
    @Test func theDayAndTheWeekGoByOneCalendar() {
        let now = CoachTime.instant("2026-12-13", "20:00", in: CoachTime.newYork)
        let monday = booking("monday", "2026-12-14", "09:00", approved: true)

        let coachs = CoachingAgenda(bookings: [monday], now: now, calendar: Self.calendar())
        #expect(coachs.today.map(\.booking) == [monday] && coachs.thisWeek.isEmpty && coachs.later.isEmpty)
        #expect(coachs.sessionsThisWeek == 1, "what is today's is this week's")

        let newYorks = CoachingAgenda(bookings: [monday], now: now, calendar: Self.calendar(zone: CoachTime.newYork))
        #expect(newYorks.today.isEmpty && newYorks.thisWeek.isEmpty && newYorks.later == [monday])
        #expect(newYorks.sessionsThisWeek == 0)
    }

    /// The week begins on the calendar's first weekday: where that is Sunday, the coming Sunday belongs to the
    /// next one.
    @Test func theWeekBeginsOnTheCalendarsFirstWeekday() {
        let sunday = booking("sunday", "2026-12-13", "20:00", approved: true)

        let european = layOut([sunday])
        let american = layOut([sunday], firstWeekday: 1)

        #expect(european.thisWeek == [sunday] && european.later.isEmpty && european.sessionsThisWeek == 1)
        #expect(american.thisWeek.isEmpty && american.later == [sunday] && american.sessionsThisWeek == 0)
    }

    /// The coach's read says how many finished sessions the two had; the card counts this one on top.
    @Test func aCardSaysWhetherTheClientIsNewOrWhichSessionThisWouldBe() {
        #expect(booking("request", "2026-12-08", "18:00").clientLine() == "New client", "a read without the count")
        #expect(clientLine(together: nil) == "New client" && clientLine(together: 0) == "New client")
        #expect(clientLine(together: 1) == "2nd session with you" && clientLine(together: 2) == "3rd session with you")
        #expect(clientLine(together: 2, locale: "ru_RU") == AppBranding.Coaches.Dashboard.sessionWithYou("3"),
                "a language whose phrase wants the plain number gets one")
    }

    /// The length and the price each keep to one line, so a wrapped line breaks between the facts, never between a
    /// number and its unit.
    @Test func aCardNamesTheOfferItsLengthAndItsPrice() {
        let priced = booking("priced", "2026-12-08", "18:00").offerLine
        let free = Booking.fixture(coach: .fixture(offers: [.fixture(name: "Trial", minutes: 30, euros: nil)])).offerLine
        let facts = priced.components(separatedBy: AppBranding.Events.captionSeparator)
        let price = Price(amount: 45, currencyCode: "EUR").text.replacingOccurrences(of: " ", with: "\u{00A0}")

        #expect(facts.count == 3 && facts.first == "Private lesson" && facts.last == price)
        #expect(facts.dropFirst().allSatisfy { !$0.contains(" ") } && facts.dropFirst().first?.contains("60") == true)
        #expect(free.hasPrefix("Trial") && free.contains("30") && free.hasSuffix(AppBranding.Events.free))
    }

    /// The stored name is a snapshot; once the account is gone the card shows the deleted user.
    @Test func aDeletedBookerIsShownAsTheDeletedUser() throws {
        let gone = try ContractSamples.decode(Booking.self, from: ContractSamples.cancelledBooking)

        #expect(gone.shownBookerName == AppBranding.DeletedUser.name)
        #expect(booking("request", "2026-12-08", "18:00").shownBookerName == "Piotr")
    }
}
