import Foundation

/// One page of the offer's story.
nonisolated struct PaywallStoryPage: Equatable, Sendable {
    let title: String
    let body: String

    /// The story, read when asked so it follows the language.
    static var all: [PaywallStoryPage] {
        typealias Copy = AppBranding.Premium
        return [
            PaywallStoryPage(title: Copy.storyMarkTitle, body: Copy.storyMarkBody),
            PaywallStoryPage(title: Copy.storyFirstTitle, body: Copy.storyFirstBody),
            PaywallStoryPage(title: Copy.storyGrowTitle, body: Copy.storyGrowBody),
        ]
    }
}

/// A plan's words on the offer: its name in the picker, what its price is for, a month of it, what the button
/// says and what is billed, each read off the plan the store gave, so nothing on the page names a price the store
/// did not.
nonisolated extension PremiumPlan {
    private typealias Copy = AppBranding.Premium

    /// "Monthly" or "Yearly"; a period the page has no word for is named by its price.
    var name: String {
        switch (period.unit, period.count) {
        case (.month, 1): Copy.monthly
        case (.year, 1): Copy.yearly
        default: displayPrice
        }
    }

    /// What the billed price is for: "a month" or "a year"; nothing for a period the page has no word for.
    var periodNote: String? {
        switch (period.unit, period.count) {
        case (.month, 1): Copy.perMonth
        case (.year, 1): Copy.perYear
        default: nil
        }
    }

    /// "8,33 zł a month" under a plan billed for longer than a month; a monthly plan's price is its own.
    var breakdown: String? {
        guard let months = period.months, months > 1, let monthlyDisplayPrice else { return nil }
        return Copy.byTheMonth(monthlyDisplayPrice)
    }

    /// "7 days free" while the store account may take the trial, counted in days.
    var trialLine: String? {
        trial?.days.map(Copy.freeDays)
    }

    /// A trial is spoken of only where the page can say how long it is.
    var buyTitle: String { trialLine == nil ? Copy.subscribe : Copy.startTrial }

    /// What is billed and when, under the button: the amount is the one the store charges.
    var billingNote: String? {
        switch (period.unit, period.count, trialLine != nil) {
        case (.year, 1, true): Copy.thenYearly(displayPrice)
        case (.month, 1, true): Copy.thenMonthly(displayPrice)
        case (.year, 1, false): Copy.billedYearly(displayPrice)
        case (.month, 1, false): Copy.billedMonthly(displayPrice)
        default: nil
        }
    }
}

nonisolated extension PremiumState {
    /// "0042": the member number as the welcome names it.
    var memberNumberText: String? {
        memberNumber.map { number in
            let digits = String(number)
            let padding = max(0, AppConfig.Premium.memberNumberDigits - digits.count)
            return String(repeating: "0", count: padding) + digits
        }
    }
}
