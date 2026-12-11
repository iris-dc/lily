import Foundation
import Testing
@testable import lily

/// Find's filter in words and as a count: what the line on the screen and the button say while it narrows the list.
struct CoachFilterLineTests {
    /// English words, kilometres and a decimal point, whatever the machine's region.
    private let locale = Locale(identifier: "en_IE")

    @Test func theDefaultsSayNothingAndCountNothing() {
        #expect(CoachFilterLine(CoachFilter(), locale: locale).parts.isEmpty)
        #expect(CoachFilter().activeCount == 0)
    }

    @Test func everyCriterionIsOnePartInTheSheetsOrder() {
        var filter = CoachFilter(sport: .tennis)
        filter.maxDistanceMeters = 20_000
        filter.maxPrice = Price(amount: 80, currencyCode: "EUR")
        filter.minRating = 4.5
        filter.days = [1, 3]

        let line = CoachFilterLine(filter, locale: locale)

        #expect(line.parts.count == 5 && filter.activeCount == 5)
        #expect(line.parts[0] == "Tennis")
        #expect(line.parts[1] == "20 km")
        #expect(line.parts[2].hasPrefix("up to ") && line.parts[2].contains("80"))
        #expect(line.parts[3] == "4.5+ rating")
        #expect(line.parts[4] == "Mon, Wed")
        #expect(line.text.hasPrefix("Tennis · 20 km · up to "))
    }

    @Test(arguments: [CoachFilter(), CoachFilter(sport: .padel), CoachFilter(days: [2])])
    func activeMeansAtLeastOneCounted(filter: CoachFilter) {
        #expect(filter.isActive == (filter.activeCount > 0))
    }

    /// The button counts the criteria and the line names them: each one alone is one of both.
    @Test func eachCriterionAloneIsCountedOnceAndNamedOnce() {
        let single: [(inout CoachFilter) -> Void] = [
            { $0.sport = .tennis },
            { $0.maxDistanceMeters = 5_000 },
            { $0.maxPrice = Price(amount: 40, currencyCode: "EUR") },
            { $0.minRating = 4 },
            { $0.days = [5] }
        ]
        for (index, change) in single.enumerated() {
            var filter = CoachFilter()
            change(&filter)
            #expect(filter.activeCount == 1, "criterion \(index) is counted once")
            #expect(CoachFilterLine(filter, locale: locale).parts.count == 1, "criterion \(index) is named once")
        }
    }
}
