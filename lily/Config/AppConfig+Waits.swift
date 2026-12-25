import Foundation

nonisolated extension AppConfig {
    /// How a wait the backend names in seconds (`Retry-After`) is said to a person: `RoundedWait` reads these.
    enum Waits {
        /// Up to here the wait is "a moment".
        static let moment: TimeInterval = 20
        /// Up to here it is "about a minute".
        static let aMinute: TimeInterval = .minute
        /// Minutes are counted one by one up to this many, and in steps of `minuteStep` above.
        static let countedMinutes = 10
        static let minuteStep = 5
        /// The most minutes named; a longer wait is "about an hour" up to `anHour`, and whole hours after.
        static let mostMinutes = 50
        static let anHour: TimeInterval = .hour
        /// The most hours named; a longer wait is "tomorrow".
        static let mostHours = 23
        /// The longest wait a `Retry-After` header is believed to name: more than any cap of the backend's. A
        /// header that names more is read as no header.
        static let longest: TimeInterval = 7 * .day
    }
}
