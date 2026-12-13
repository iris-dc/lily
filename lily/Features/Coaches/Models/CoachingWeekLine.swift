import Foundation

/// The Coaching pane's week in one line: how many confirmed sessions the week holds, how many of the people in
/// them are new to the coach, and the coach's rating. A part with nothing to say is left out: no new client, no
/// review yet. The count of sessions always stands, since none is an answer too.
nonisolated struct CoachingWeekLine: Equatable, Sendable {
    let sessions: Int
    let newClients: Int
    /// The average over the coach's reviews; `nil` while nobody reviewed them.
    let rating: Double?

    init(agenda: CoachingAgenda, rating: CoachRating) {
        sessions = agenda.sessionsThisWeek
        newClients = agenda.newClientsThisWeek
        self.rating = rating.average
    }

    /// "6 sessions", "2 new clients": the parts that are counted.
    var counts: [String] {
        let copy = AppBranding.Coaches.Dashboard.self
        return [copy.sessions(sessions)] + (newClients > 0 ? [copy.newClients(newClients)] : [])
    }

    /// "4.9": the number the screen draws after its star.
    var ratingText: String? { rating.map { RatingNumber.text($0, locale: AppLocale.locale) } }

    /// The line read aloud, the rating named where the screen draws a star: "6 sessions · 2 new clients · Rating 4.9".
    var spokenText: String {
        AppBranding.Groups.caption(counts + (ratingText.map { [AppBranding.Rating.label($0)] } ?? []))
    }
}
