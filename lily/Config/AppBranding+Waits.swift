import Foundation

nonisolated extension AppBranding {
    /// When to come back, said with the wait the backend named, rounded up to what a person plans by.
    enum Waits {
        static func tryAgain(after seconds: TimeInterval) -> String {
            switch RoundedWait(seconds: seconds) {
            case .moment: localized("Try again in a moment.")
            case .minute: localized("Try again in about a minute.")
            case .minutes(let count): localized("Try again in about \(count) minutes.")
            case .hour: localized("Try again in about an hour.")
            case .hours(let count): localized("Try again in about \(count) hours.")
            case .tomorrow: localized("Try again tomorrow.")
            }
        }
    }
}
