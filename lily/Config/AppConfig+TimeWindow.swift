import Foundation

nonisolated extension AppConfig {
    /// How far from now an instant sent for a game, a tournament or a match may lie. The backend refuses one outside
    /// its window (`time-window.*`) with a bare 400, so the forms offer and accept a little less, and a clock that is
    /// somewhat off never earns it.
    enum TimeWindow {
        /// The backend's window, its two ends included; the mocks answer by it.
        static let backendPast: TimeInterval = .day
        static let backendFuture: TimeInterval = 731 * .day
        /// The years ahead the forms take; the number their hint names.
        static let futureYears = 2
        /// A day inside the backend's.
        static let future: TimeInterval = TimeInterval(futureYears * 365) * .day
        /// The hours back the forms take; the number the match form's hint names.
        static let pastHours = 23
        /// An hour inside the backend's: how far back a new registration deadline or match time may lie.
        static let past: TimeInterval = TimeInterval(pastHours) * .hour
        /// How far inside the forms' past end a picker begins: the wheels answer whole minutes, and the check reads
        /// the clock after the picker did, so the first time offered is one the form takes.
        static let pickerMargin: TimeInterval = 5 * .minute
        /// The stored instants an edit may send back unchanged, however far from now (the backend's `kept-from` and
        /// `kept-until`, both ends included): one outside was written before the window and must be replaced.
        static let keptFrom = Date(timeIntervalSince1970: 1_577_836_800)
        static let keptUntil = Date(timeIntervalSince1970: 4_102_444_800)
    }
}
