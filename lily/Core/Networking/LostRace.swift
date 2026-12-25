import Foundation

/// `TRY_AGAIN` (`AppError.tryAgain`) means a write lost a race that is safe to rerun, so one repeat after a short
/// pause spares the user a second tap. When the answer names its wait (`AppError.tryAgainLater`, the backend's
/// `Retry-After`: an earlier request of the same write still holds it) the one repeat comes after that wait, as
/// long as it is no longer than `AppConfig.API.tryAgainLaterMaxWait`; a longer one is not waited out, and neither
/// is one that is no wait (a negative, not a number). A second refusal of either kind is treated like any other.
enum LostRace {
    static func attemptTwice<Value>(delay: Duration,
                                    sleep: Sleep = systemSleep,
                                    logger: any Logging,
                                    category: LogCategory,
                                    retrying what: String,
                                    _ attempt: () async throws -> Value) async throws -> Value {
        do {
            return try await attempt()
        } catch AppError.tryAgain {
            logger.info(category, "\(what) lost a race; retrying once")
            try await sleep(delay)
            return try await attempt()
        } catch AppError.tryAgainLater(let retryAfter) where (0...AppConfig.API.tryAgainLaterMaxWait).contains(retryAfter) {
            logger.info(category, "\(what) is held by an earlier request; retrying once in \(Int(retryAfter.rounded(.up))) s")
            try await sleep(.seconds(retryAfter))
            return try await attempt()
        }
    }
}
