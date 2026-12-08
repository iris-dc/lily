import Foundation

/// The coach's bookings as the Coaching pane lays them out at one moment: the requests to answer, the confirmed
/// sessions of the device's week and the ones after it. A booking is judged by how it reads at `now`, so a request
/// whose start passed unanswered is no longer one to answer, whatever the list loaded earlier still says.
nonisolated struct CoachingAgenda: Equatable, Sendable {
    /// Requests that can still be answered, the nearest start first.
    let requests: [Booking]
    /// Confirmed sessions that have not ended and start before the week is over, the nearest first.
    let thisWeek: [Booking]
    /// Confirmed sessions of the weeks after.
    let later: [Booking]
    /// Confirmed sessions that start in the device's week, the finished ones included: the stats line's number.
    let sessionsThisWeek: Int

    /// `bookings` in the backend's order, by start.
    init(bookings: [Booking], now: Date, calendar: Calendar) {
        let week = WeekSpan(containing: now, calendar: calendar)
        let confirmed = bookings.filter { $0.status == .approved }
        let ahead = confirmed.filter { !$0.hasEnded(now: now) }
        requests = bookings.filter { $0.canAnswer(now: now) }
        thisWeek = ahead.filter { $0.startsAt < week.end }
        later = ahead.filter { $0.startsAt >= week.end }
        sessionsThisWeek = confirmed.filter { week.contains($0.startsAt) }.count
    }

    var hasSessions: Bool { !thisWeek.isEmpty || !later.isEmpty }
}

nonisolated extension Booking {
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
        let facts = [offer.lengthText, offer.priceText].map { $0.replacingOccurrences(of: " ", with: "\u{00A0}") }
        return AppBranding.Groups.caption([offer.name] + facts)
    }
}
