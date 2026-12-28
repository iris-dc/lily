import Foundation

/// The backend's `EventSummary`: a game as a profile's "Games together" row shows it. The summary is not the whole
/// event; Activity's rows fetch the detail by id (`EventDestination`), a profile's stay rows alone.
nonisolated struct EventSummary: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let title: String
    let type: EventType
    let startsAt: Date
    let locationName: String
    /// The game's finish, where the summary was made of a game held in full (the history's rows); the backend's
    /// own summary carries none.
    var endsAt: Date?

    init(id: String, title: String, type: EventType, startsAt: Date, locationName: String, endsAt: Date? = nil) {
        self.id = id
        self.title = title
        self.type = type
        self.startsAt = startsAt
        self.locationName = locationName
        self.endsAt = endsAt
    }

    /// An event the caller holds in full, reduced to its summary (the history, the mock profiles).
    init(_ event: SportEvent) {
        self.init(id: event.id,
                  title: event.title,
                  type: event.type,
                  startsAt: event.startsAt,
                  locationName: event.locationName,
                  endsAt: event.endsAt)
    }

    /// "Football · 2 Oct 2026 · Tempelhofer Feld".
    var caption: String {
        AppBranding.Groups.caption([type.displayName, startsAt.formatted(LilyTheme.DateStyles.date), locationName])
    }

    /// Whether the game is over at `moment`: past its finish, or with none, a day past its start. The history
    /// lists a game from the moment it begins, so until then all a row can say is that it started.
    func isOver(at moment: Date) -> Bool {
        (endsAt ?? startsAt.addingTimeInterval(AppConfig.Activity.gameWithoutFinishLasts)) <= moment
    }

    /// The caption of a history row, led by what is known of the game at `moment`: "Ended", or "Started" while
    /// it may still be going.
    func historyCaption(at moment: Date) -> String {
        let marker = isOver(at: moment) ? AppBranding.Events.ended : AppBranding.Events.started
        return AppBranding.Groups.caption([marker, type.displayName,
                                           startsAt.formatted(LilyTheme.DateStyles.date), locationName])
    }
}
