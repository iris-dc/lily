import Foundation
import Testing
@testable import lily

/// The sessions that are over, as the Coaching pane lists them last: which bookings they are, in which order, and
/// what each row says of the session and of its notes.
@MainActor
struct CoachingAgendaRecentTests {
    /// Tuesday 8 December 2026, noon in Berlin: the week runs from Monday the 7th to Sunday the 13th.
    nonisolated private static let now = CoachTime.instant("2026-12-08", "12:00")
    private static let own = Coach.fixture(id: TestFixtures.user.id)

    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        calendar.firstWeekday = 2
        return calendar
    }

    /// British wording on the pane's Berlin clock, whatever the machine is set to.
    private var format: SessionTimeFormat {
        SessionTimeFormat(locale: Locale(identifier: "en_GB"), calendar: Self.calendar)
    }

    /// An hour's lesson with the caller's coach, booked by Piotr: approved the day before the clock, or waiting.
    private func booking(_ id: String, _ day: String, _ time: String, approved: Bool = true) -> Booking {
        let request = Booking.fixture(id: id,
                                      coach: Self.own,
                                      bookerId: "u-piotr",
                                      bookerName: "Piotr",
                                      startsAt: CoachTime.instant(day, time))
        return approved ? request.approving(at: Self.now - .day) : request
    }

    /// The bookings, in the backend's order by start, as the pane lays them out at noon on Tuesday unless the
    /// test names another moment.
    private func layOut(_ bookings: [Booking], at moment: Date = Self.now) -> CoachingAgenda {
        CoachingAgenda(bookings: bookings, now: moment, calendar: Self.calendar)
    }

    /// Every confirmed session that has ended is listed, the latest first, as far back as the list reaches; one
    /// of today stands in Today as well. A request that was missed, a session called off and one still to come
    /// are none.
    @Test func theConfirmedSessionsThatAreOverStandLatestFirst() {
        let lastMonth = booking("last-month", "2026-11-10", "18:00")
        let lastWeek = booking("last-week", "2026-12-01", "18:00")
        let cancelled = booking("cancelled", "2026-12-02", "18:00").cancelling(by: .booker)
        let missed = booking("missed", "2026-12-03", "18:00", approved: false)
        let yesterday = booking("yesterday", "2026-12-07", "10:00")
        let thisMorning = booking("this-morning", "2026-12-08", "08:00")
        let underWay = booking("under-way", "2026-12-08", "11:30")
        let tonight = booking("tonight", "2026-12-08", "18:00")
        let nextWeek = booking("next-week", "2026-12-15", "19:00")

        let agenda = layOut([lastMonth, lastWeek, cancelled, missed, yesterday, thisMorning, underWay, tonight, nextWeek])

        #expect(agenda.recent.map(\.id) == ["this-morning", "yesterday", "last-week", "last-month"])
        #expect(agenda.recent.map(\.booking) == [thisMorning, yesterday, lastWeek, lastMonth])
        #expect(agenda.today.map(\.id) == ["this-morning", "under-way", "tonight"], "one of today stands in Today as well")
        #expect(agenda.thisWeek.isEmpty && agenda.later == [nextWeek], "and no finished one among the sessions ahead")
        #expect(layOut([cancelled, missed, tonight, nextWeek]).recent.isEmpty)
    }

    /// The list follows the pane's clock: a session joins it at the moment it ends.
    @Test func aSessionJoinsTheListTheMomentItEnds() {
        let session = booking("session", "2026-12-08", "11:30")
        let end = CoachTime.instant("2026-12-08", "12:30")

        #expect(layOut([session], at: end - 1).recent.isEmpty)
        #expect(layOut([session], at: end).recent.map(\.id) == ["session"])
    }

    /// A row names what the session was and its day. It carries the mark of the notes once they are written,
    /// invites them while the coach may write them, and says nothing of them for someone whose account is gone.
    @Test func aRowNamesTheSessionAndSaysWhatThereIsOfItsNotes() throws {
        let draft = SessionNotesDraft(summary: "We worked on the serve toss.", homework: "")
        let written = booking("written", "2026-12-01", "18:00").writingNotes(draft, at: Self.now - .day)
        let orphaned = try booking("orphaned", "2026-12-05", "10:00").withBookerGone()
        let bare = booking("bare", "2026-12-07", "10:00")

        let rows = layOut([written, orphaned, bare]).recent
        try #require(rows.map(\.id) == ["bare", "orphaned", "written"])

        #expect(rows[0].invitesNotes && !rows[0].hasNotes && rows[0].notesLine == AppBranding.Coaches.Notes.write)
        #expect(!rows[1].invitesNotes && !rows[1].hasNotes && rows[1].notesLine == nil,
                "nothing more is taken about someone who left")
        #expect(rows[2].hasNotes && !rows[2].invitesNotes && rows[2].notesLine == AppBranding.Coaches.Notes.cardMark)
        #expect(rows[0].facts(format, relativeTo: Self.now) == AppBranding.Groups.caption(["Private lesson", "Yesterday"]))
        #expect(rows[2].facts(format, relativeTo: Self.now) == AppBranding.Groups.caption(["Private lesson", "Tue 1 Dec"]))
    }
}
