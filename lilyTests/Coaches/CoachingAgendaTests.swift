import Foundation
import Testing
@testable import lily

/// The coach's bookings as the Coaching pane sections them at one moment, and what a card says about the client and
/// the offer.
@MainActor
struct CoachingAgendaTests {
    /// Tuesday 8 December 2026, noon in Berlin: the week runs from Monday the 7th to Sunday the 13th.
    private static let now = CoachTime.instant("2026-12-08", "12:00")
    private static let own = Coach.fixture(id: TestFixtures.user.id)

    private static func calendar(firstWeekday: Int = 2) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        calendar.firstWeekday = firstWeekday
        return calendar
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

    /// The bookings, in the backend's order by start, as the pane lays them out at noon on Tuesday.
    private func layOut(_ bookings: [Booking], firstWeekday: Int = 2) -> CoachingAgenda {
        CoachingAgenda(bookings: bookings, now: Self.now, calendar: Self.calendar(firstWeekday: firstWeekday))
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
        #expect(!agenda.hasSessions && agenda.sessionsThisWeek == 0)
    }

    /// A session in progress still stands; a finished one leaves the agenda and keeps its place in the week's count.
    @Test func confirmedSessionsSplitIntoThisWeekAndLater() {
        let lastWeek = booking("last-week", "2026-12-01", "18:00", approved: true)
        let finished = booking("finished", "2026-12-07", "10:00", approved: true)
        let running = booking("running", "2026-12-08", "11:30", approved: true)
        let sunday = booking("sunday", "2026-12-13", "20:00", approved: true)
        let nextMonday = booking("next-monday", "2026-12-14", "00:00", approved: true)

        let agenda = layOut([lastWeek, finished, running, sunday, nextMonday])

        #expect(agenda.thisWeek == [running, sunday] && agenda.later == [nextMonday])
        #expect(agenda.hasSessions && agenda.requests.isEmpty)
        #expect(agenda.sessionsThisWeek == 3, "the finished one of this week counts, last week's does not")
    }

    /// The week is the device's own: where it begins on Sunday, the coming Sunday belongs to the next one.
    @Test func theWeekIsTheDevices() {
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
