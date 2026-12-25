import Foundation

/// A wait as a person plans by it, never shorter than the wait itself: seconds are rounded up to the next step
/// (`AppConfig.Waits`), since "try again in 40 minutes" must hold when the 40 minutes are over.
nonisolated enum RoundedWait: Equatable, Sendable {
    case moment
    case minute
    case minutes(Int)
    case hour
    case hours(Int)
    case tomorrow

    /// Total: whatever number it is given, it answers a step. What is no wait at all (zero, a negative, not a
    /// number) is a moment, and what is past every step, infinity included, is tomorrow; no value reaches an
    /// integer it does not fit.
    init(seconds: TimeInterval) {
        let limits = AppConfig.Waits.self
        if !(seconds > limits.moment) {
            self = .moment
        } else if seconds <= limits.aMinute {
            self = .minute
        } else if seconds <= limits.anHour {
            let minutes = Self.minutes(in: seconds)
            self = minutes <= limits.mostMinutes ? .minutes(minutes) : .hour
        } else if seconds <= TimeInterval(limits.mostHours) * .hour {
            self = .hours(Int((seconds / .hour).rounded(.up)))
        } else {
            self = .tomorrow
        }
    }

    /// The minutes to name for a wait of an hour at most: each one up to `countedMinutes`, the next step of
    /// `minuteStep` above.
    private static func minutes(in seconds: TimeInterval) -> Int {
        let limits = AppConfig.Waits.self
        let minutes = Int((seconds / .minute).rounded(.up))
        guard minutes > limits.countedMinutes else { return minutes }
        return ((minutes + limits.minuteStep - 1) / limits.minuteStep) * limits.minuteStep
    }
}
