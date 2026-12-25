import Foundation
import Testing
@testable import lily

/// A wait in seconds as a person plans by it: rounded up, never down, so that what the sentence names has passed
/// when the wait has.
struct RoundedWaitTests {
    @Test(arguments: [(1.0, RoundedWait.moment), (20, .moment), (21, .minute), (60, .minute),
                      (61, .minutes(2)), (120, .minutes(2)), (121, .minutes(3)), (600, .minutes(10)),
                      (601, .minutes(15)), (900, .minutes(15)), (901, .minutes(20)), (2_220, .minutes(40)),
                      (3_000, .minutes(50)), (3_001, .hour), (3_600, .hour), (3_601, .hours(2)),
                      (5_400, .hours(2)), (7_200, .hours(2)), (7_201, .hours(3)), (82_800, .hours(23)),
                      (82_801, .tomorrow), (86_400, .tomorrow), (172_800, .tomorrow)])
    func aWaitIsRoundedUpToTheNextStep(seconds: Double, expected: RoundedWait) {
        #expect(RoundedWait(seconds: seconds) == expected)
    }

    /// Whatever number it is handed, a step answers it and a sentence says it: no value reaches an integer it
    /// does not fit. What is no wait is a moment; what is past every step is tomorrow.
    @Test func everyNumberAnswersAStep() {
        let none: [Double] = [.nan, -.infinity, -5, 0, -.greatestFiniteMagnitude, .leastNonzeroMagnitude]
        let endless: [Double] = [.infinity, 1e30, .greatestFiniteMagnitude, 1e12]
        for seconds in none {
            #expect(RoundedWait(seconds: seconds) == .moment, "\(seconds)")
            #expect(AppBranding.Waits.tryAgain(after: seconds) == "Try again in a moment.")
        }
        for seconds in endless {
            #expect(RoundedWait(seconds: seconds) == .tomorrow, "\(seconds)")
            #expect(AppBranding.Waits.tryAgain(after: seconds) == "Try again tomorrow.")
        }
    }

    /// No step names less than the wait: what is said has passed once the wait has.
    @Test func noStepNamesLessThanTheWait() {
        for seconds in stride(from: 61.0, through: 82_800, by: 37) {
            switch RoundedWait(seconds: seconds) {
            case .minutes(let count): #expect(Double(count) * 60 >= seconds, "\(seconds) s said as \(count) minutes")
            case .hour: #expect(seconds <= 3_600)
            case .hours(let count): #expect(Double(count) * 3_600 >= seconds, "\(seconds) s said as \(count) hours")
            case .moment, .minute, .tomorrow: Issue.record("\(seconds) s left the counted steps")
            }
        }
    }

    /// A moment and a minute are two waits and two wordings, in Ukrainian as elsewhere.
    @Test func aMomentIsNotAMinuteInUkrainian() {
        let context = AppLocale.Context(language: .ukrainian, current: { Locale(identifier: "en_US") })
        let (moment, minute) = AppLocale.$scoped.withValue(context) {
            (AppBranding.Waits.tryAgain(after: 5), AppBranding.Waits.tryAgain(after: 45))
        }
        #expect(moment == "Спробуйте знову за мить." && minute.contains("хвилину") && !moment.contains("хвилин"))
    }

    @Test func theSentencesNameTheStep() {
        let copy = AppBranding.Waits.self
        #expect(copy.tryAgain(after: 5) == "Try again in a moment.")
        #expect(copy.tryAgain(after: 60) == "Try again in about a minute.")
        #expect(copy.tryAgain(after: 2_220) == "Try again in about 40 minutes.")
        #expect(copy.tryAgain(after: 3_600) == "Try again in about an hour.")
        #expect(copy.tryAgain(after: 20_000) == "Try again in about 6 hours.")
        #expect(copy.tryAgain(after: 86_400) == "Try again tomorrow.")
    }
}
