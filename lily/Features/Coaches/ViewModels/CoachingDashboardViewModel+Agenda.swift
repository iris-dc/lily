import Foundation

/// The Coaching pane as it reads at a moment: the own coach behind it, the pane's one calendar, the agenda and
/// the number that waits for the coach's answer. Out of the main file, which is at the type-body limit.
extension CoachingDashboardViewModel {
    var rating: CoachRating { store.coach?.rating ?? .none }
    /// The coach whose pane this is, for the page they pass on; none until the store has read it.
    var ownCoach: Coach? { store.coach }
    /// Off the list by the coach's own switch.
    var isPaused: Bool { store.coach.map { !$0.listed } ?? false }

    /// The pane's one calendar: the device's, on the coach's own clock, so today, the week and every time the
    /// pane words are the coach's wherever the device is. The clock is the own coach's; until that is known, the
    /// one the bookings carry.
    var calendar: Calendar {
        var calendar = deviceCalendar
        calendar.timeZone = store.coach?.zone ?? bookings.first?.zone ?? deviceCalendar.timeZone
        return calendar
    }

    /// Whether the device's clock shows another time at `moment` than the pane's: the pane then says whose clock
    /// its times are on.
    func isOnAnotherClock(at moment: Date) -> Bool {
        deviceCalendar.timeZone.secondsFromGMT(for: moment) != calendar.timeZone.secondsFromGMT(for: moment)
    }

    /// The pane as it reads at `moment`.
    func agenda(at moment: Date) -> CoachingAgenda {
        CoachingAgenda(bookings: bookings, now: moment, calendar: calendar)
    }

    /// The pane as it reads by the clock the writes are judged by.
    var agenda: CoachingAgenda { agenda(at: now()) }

    /// How many bookings wait for the coach's answer at `moment`, the requests and the new times clients
    /// proposed: with the packs asked of the coach, the number in the pane's title, which names the minute the
    /// pane is drawn at.
    func waitingCount(at moment: Date) -> Int {
        bookings.count { $0.waitsForCoach(now: moment) }
    }

    /// The same by the clock the writes are judged by.
    var waitingCount: Int { waitingCount(at: now()) }
}
