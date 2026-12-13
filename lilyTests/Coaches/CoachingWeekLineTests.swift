import Foundation
import Testing
@testable import lily

/// The Coaching pane's week in one line: what it counts from the agenda, what it leaves out and how it reads.
@MainActor
struct CoachingWeekLineTests {
    /// Tuesday 8 December 2026, noon in Berlin: the week runs from Monday the 7th to Sunday the 13th.
    private static let now = CoachTime.instant("2026-12-08", "12:00")
    private static let own = Coach.fixture(id: TestFixtures.user.id)
    /// Ten reviews that average 4.9.
    private static let reviewed = CoachRating(distribution: [0, 0, 0, 1, 9])

    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        calendar.firstWeekday = 2
        return calendar
    }

    /// An evening hour with the caller's coach as the coach reads it: who asked, and how often the two met before.
    private func request(_ id: String, _ day: String, from booker: String, together: Int? = nil) -> Booking {
        Booking.fixture(id: id,
                        coach: Self.own,
                        bookerId: "u-\(booker)",
                        bookerName: booker,
                        startsAt: CoachTime.instant(day, "18:00"))
            .read(by: .coach, now: Self.now, sessionsTogether: together)
    }

    /// The same, confirmed a week ago.
    private func session(_ id: String, _ day: String, with booker: String, together: Int? = nil) -> Booking {
        request(id, day, from: booker, together: together).approving(at: Self.now - 7 * .day)
    }

    private func line(_ bookings: [Booking], rating: CoachRating = .none) -> CoachingWeekLine {
        let agenda = CoachingAgenda(bookings: bookings, now: Self.now, calendar: Self.calendar)
        return CoachingWeekLine(agenda: agenda, rating: rating)
    }

    /// The week's confirmed sessions are counted, the finished one too; someone the coach never had before is
    /// counted once, however many sessions they hold; a request, last week and next week count for nothing.
    @Test func theLineCountsTheWeeksSessionsAndThePeopleNewToTheCoach() {
        let week = line([session("last-week", "2026-12-01", with: "Ewa"),
                         session("ola-monday", "2026-12-07", with: "Ola"),
                         session("tomek", "2026-12-09", with: "Tomek", together: 3),
                         session("ida-thursday", "2026-12-10", with: "Ida", together: 0),
                         request("jan", "2026-12-11", from: "Jan"),
                         session("ida-saturday", "2026-12-12", with: "Ida", together: 0),
                         session("next-week", "2026-12-15", with: "Kuba")],
                        rating: Self.reviewed)
        let number = RatingNumber.text(4.9, locale: AppLocale.locale)

        #expect(week.sessions == 4 && week.newClients == 2 && week.rating == 4.9)
        #expect(week.counts == ["4 sessions", "2 new clients"] && week.ratingText == number)
        #expect(week.spokenText == "4 sessions · 2 new clients · " + AppBranding.Rating.label(number),
                "the star is drawn, so the rating is named aloud")
    }

    /// No new client and no review yet say nothing; the sessions always stand, since none is an answer too.
    @Test func aPartWithNothingToSayIsLeftOut() {
        let returning = line([session("tomek", "2026-12-09", with: "Tomek", together: 3)])
        #expect(returning.counts == ["1 session"] && returning.ratingText == nil)
        #expect(returning.spokenText == "1 session")

        let empty = line([])
        #expect(empty.counts == ["0 sessions"] && empty.spokenText == "0 sessions")

        let oneNew = line([session("ida", "2026-12-10", with: "Ida")])
        #expect(oneNew.counts == ["1 session", "1 new client"], "a read without the count is a new client's")
    }
}
