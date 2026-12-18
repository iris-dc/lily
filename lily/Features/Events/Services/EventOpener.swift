import Foundation

/// Fetches a game by id and pushes its detail through `AppNavigation.openFromNotification`: the inbox's reminder card
/// and a tapped reminder notification both go through it. A game that is gone or unreachable reaches the popup;
/// cancellation stays quiet. The game and the popup are for the caller who tapped: an answer that comes after their
/// session opens nothing and says nothing, where it would be waiting for whoever signs in next.
final class EventOpener {
    private let events: any EventRepository
    private let navigation: AppNavigation
    /// Whether what was fetched is still the caller's to be taken to: not after their session.
    private let places: any PlaceKeeping
    private let errorCenter: ErrorCenter
    private let logger: any Logging

    init(events: any EventRepository,
         navigation: AppNavigation,
         places: any PlaceKeeping,
         errorCenter: ErrorCenter,
         logger: any Logging) {
        self.events = events
        self.navigation = navigation
        self.places = places
        self.errorCenter = errorCenter
        self.logger = logger
    }

    /// `source` names what asked (a reminder, a notification) in the warning when the game cannot be opened.
    @discardableResult
    func open(eventID: String, from source: String) async -> Bool {
        let asked = places.stand()
        let what = "Event \(eventID) behind \(source)"
        do {
            let event = try await events.event(id: eventID)
            guard places.isStillCaller(at: asked, orDrop: what) else { return false }
            navigation.openFromNotification(event)
            return true
        } catch {
            guard !AppError.isCancellation(error), places.isStillCaller(at: asked, orDrop: what) else { return false }
            logger.warning(.events, "Event \(eventID) behind \(source) is unavailable: \(error)")
            errorCenter.report(error)
            return false
        }
    }
}
