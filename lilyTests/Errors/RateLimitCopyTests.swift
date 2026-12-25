import Foundation
import Testing
@testable import lily

/// What a 429 says. A moment's throttle asks for a few seconds, as before. A wait the backend names in minutes or
/// hours is an account's allowance used up (games made in an hour, tournaments in a day, renames in an hour,
/// requests to a coach in a day): the popup says so and names the wait as a person plans by it.
struct RateLimitCopyTests {
    private func message(_ retryAfter: TimeInterval?) -> ErrorMessage {
        ErrorMessageMapper.message(for: .rateLimited(retryAfter: retryAfter))
    }

    @Test func aMomentsThrottleKeepsItsCopy() {
        for retryAfter in [nil, 1, 30, AppConfig.API.longRetryAfter] as [TimeInterval?] {
            #expect(message(retryAfter).title == "Slow down a moment")
            #expect(message(retryAfter).body == "Too many requests. Try again in a few seconds.")
        }
    }

    @Test func anAccountsCapNamesTheWait() {
        let limit = "You've done this as often as you can for now."
        #expect(message(61).title == "That's the limit for now")
        #expect(message(61).body == "\(limit) Try again in about 2 minutes.")
        #expect(message(2_200).body == "\(limit) Try again in about 40 minutes.")
        #expect(message(3_500).body == "\(limit) Try again in about an hour.")
        #expect(message(40_000).body == "\(limit) Try again in about 12 hours.")
        #expect(message(86_000).body == "\(limit) Try again tomorrow.")
    }

    /// `TRY_AGAIN` that names its wait: an earlier request of the same send still holds its attachments. The
    /// sentence says that and when to come back, never that someone else made a change.
    @Test func aSendStillHeldSaysSoAndWhenToComeBack() {
        let held = ErrorMessageMapper.message(for: .tryAgainLater(retryAfter: 5))
        #expect(held.title == "Not sent yet")
        #expect(held.body == "An earlier try is still going through. Try again in a moment.")
        #expect(ErrorMessageMapper.message(for: .tryAgainLater(retryAfter: 45)).body
            == "An earlier try is still going through. Try again in about a minute.")
        #expect(ErrorMessageMapper.message(for: .tryAgainLater(retryAfter: 80)).body
            == "An earlier try is still going through. Try again in about 2 minutes.")
        #expect(held != ErrorMessageMapper.message(for: .tryAgain))
    }

    /// A wait that is no number the app can count still gets a popup: the copy never traps on it.
    @Test func aWaitNoIntegerHoldsStillHasItsCopy() {
        for retryAfter in [.infinity, -.infinity, .nan, 1e30, -5, .greatestFiniteMagnitude] as [TimeInterval] {
            #expect(!message(retryAfter).body.isEmpty, "\(retryAfter)")
            let held = ErrorMessageMapper.message(for: .tryAgainLater(retryAfter: retryAfter))
            #expect(held.body.hasPrefix("An earlier try is still going through. Try again"), "\(retryAfter)")
        }
    }

    /// Both are states a screen shows, never faults: asked for by the lists that pick a log line's level.
    @Test func bothAreExpectedRefusals() {
        #expect(AppError.rateLimited(retryAfter: 3_000).isRateLimit && AppError.rateLimited(retryAfter: nil).isRateLimit)
        #expect(!AppError.tryAgain.isRateLimit && !AppError.eventLimit.isRateLimit)
        #expect(AppError.tryAgain.asksForAnotherTry && AppError.tryAgainLater(retryAfter: 2).asksForAnotherTry)
        #expect(!AppError.network.asksForAnotherTry)
        #expect(AppError.tryAgainLater(retryAfter: 2).isChatRefusal)
    }
}
