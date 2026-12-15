import Foundation

/// The coach's bookings as the Coaching pane lays them out at one moment: the requests to answer and the new times
/// clients proposed, today's confirmed sessions as a line of hours, the confirmed sessions of the rest of the week
/// and the ones after it, and the ones that are over. A function of the bookings, the moment and one calendar,
/// the pane's: its zone says which day is today, and with its first weekday where the week begins and ends, so
/// the day and the week never disagree. A booking is judged by how it reads at `now`, so a request whose start
/// passed unanswered is no longer one to answer, nor is a proposed time that has passed, whatever the list
/// loaded earlier still says.
nonisolated struct CoachingAgenda: Equatable, Sendable {
    /// Requests that can still be answered, the nearest start first.
    let requests: [Booking]
    /// Confirmed sessions whose client proposed a new time the coach has yet to answer, the nearest start first:
    /// to answer beside the requests. The list points at them: each still stands under its day or its week.
    let proposals: [Booking]
    /// Confirmed sessions that start today, by start, the ones that are over included.
    let today: [CoachingTodayRow]
    /// Confirmed sessions of other days that have not ended and start before the week is over, the nearest first.
    let thisWeek: [Booking]
    /// Confirmed sessions of the weeks after.
    let later: [Booking]
    /// Confirmed sessions that have ended, the latest first, as far back as the coach's bookings reach
    /// (`AppConfig.Coaches.bookingsLookback`): the way to a finished session's page and its notes. One that
    /// started today stands in Today as well.
    let recent: [CoachingRecentRow]
    /// Confirmed sessions that start in the week, the finished ones included: the week line's number.
    let sessionsThisWeek: Int
    /// The people in those sessions the coach has not coached before, each counted once.
    let newClientsThisWeek: Int

    /// `bookings` in the backend's order, by start.
    init(bookings: [Booking], now: Date, calendar: Calendar) {
        let week = WeekSpan(containing: now, calendar: calendar)
        let confirmed = bookings.filter { $0.status == .approved }
        let ofToday = confirmed.filter { calendar.isDate($0.startsAt, inSameDayAs: now) }
        let ofThisWeek = confirmed.filter { week.contains($0.startsAt) }
        // Today has a section of its own, so its sessions stand in neither list under it.
        let ahead = confirmed.filter { !$0.hasEnded(now: now) && !calendar.isDate($0.startsAt, inSameDayAs: now) }
        requests = bookings.filter { $0.canAnswer(now: now) }
        proposals = confirmed.filter { $0.mustAnswerProposal(as: .coach, now: now) }
        today = ofToday.map { booking in
            CoachingTodayRow(booking: booking,
                             hasEnded: booking.hasEnded(now: now),
                             proposal: ListedProposal(booking: booking, role: .coach, now: now))
        }
        thisWeek = ahead.filter { $0.startsAt < week.end }
        later = ahead.filter { $0.startsAt >= week.end }
        recent = confirmed.filter { $0.hasEnded(now: now) }.reversed().map { CoachingRecentRow(booking: $0, now: now) }
        sessionsThisWeek = ofThisWeek.count
        newClientsThisWeek = Set(ofThisWeek.filter(\.isNewClient).map(\.bookerId)).count
    }

    /// How many bookings wait for the coach's answer: with the packs asked of the coach (`CoachingPacks`), the
    /// number beside "To answer".
    var toAnswerCount: Int { requests.count + proposals.count }

    /// Which sessions stand where under what is to answer, by the bookings' ids: with `CoachingToAnswer.cards`,
    /// what a card's leaving a section, or its arrival in one, is animated on. The same while the same bookings
    /// stand in the same places, whatever else changed on them.
    var cards: [[String]] {
        [today.map(\.id), thisWeek.map(\.id), later.map(\.id), recent.map(\.id)]
    }
}

nonisolated extension Booking {
    /// Whether the coach has something to answer about the booking at `now`: a request to approve or decline, or
    /// a new time the client proposed. What the pane's title counts, each booking once.
    func waitsForCoach(now: Date) -> Bool {
        canAnswer(now: now) || mustAnswerProposal(as: .coach, now: now)
    }

    /// The booker's name as the coach's rows show it: the localized "Deleted user" once the account is gone.
    var shownBookerName: String { Tombstone.displayName(bookerName, deleted: bookerDeleted) }

    /// "New client", or which session with the coach this one would be: the earlier ones together, plus this.
    func clientLine(format: SessionTimeFormat = SessionTimeFormat()) -> String {
        guard !isNewClient, let earlier = sessionsTogether else { return AppBranding.Coaches.Dashboard.newClient }
        return AppBranding.Coaches.Dashboard.sessionWithYou(format.ordinal(earlier + 1))
    }

    /// "Lesson · 60 min · €40": what was asked for. The length and the price each keep to one line, so a wrapped
    /// line breaks between them, never between a number and its unit.
    var offerLine: String {
        AppBranding.Groups.caption([offer.name, offer.lengthText.unbroken, offer.priceText.unbroken])
    }
}
