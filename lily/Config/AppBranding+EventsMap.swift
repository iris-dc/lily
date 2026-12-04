import Foundation

/// The map's panel for a selected pin.
nonisolated extension AppBranding.Events {
    /// The link from a pulled-up panel to the event's, or the tournament's, own page.
    static var eventPage: String { localized("Event page") }
    static var tournamentPage: String { localized("Tournament page") }
    /// The grabber's two actions, for those who cannot drag.
    static var showDetails: String { localized("Show details") }
    static var hideDetails: String { localized("Hide details") }
    /// Which of the events on one spot the panel shows ("2 of 3"), and the steps to its neighbours.
    static func position(_ position: Int, of count: Int) -> String {
        localized("\(position) of \(count)")
    }
    static var previousHere: String { localized("Previous (here)") }
    static var nextHere: String { localized("Next (here)") }
}
