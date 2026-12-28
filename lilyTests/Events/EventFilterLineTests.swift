import Foundation
import Testing
@testable import lily

/// The filter in words: what the section on Explore says while the filter narrows it.
struct EventFilterLineTests {
    /// English words, kilometres and a decimal point, whatever the machine's region.
    private let locale = Locale(identifier: "en_IE")

    private func line(_ change: (inout EventFilter) -> Void) -> EventFilterLine {
        var filter = EventFilter()
        change(&filter)
        return EventFilterLine(filter, locale: locale)
    }

    @Test func theDefaultsSayNothing() {
        #expect(EventFilterLine(EventFilter(), locale: locale).parts.isEmpty)
        #expect(EventFilterLine(EventFilter(), locale: locale).text.isEmpty)
    }

    @Test func sportsAreNamedInTheSheetsOrderAndCountedPastTheFirstFew() {
        #expect(line { $0.types = [.tennis, .football] }.parts == ["Football, Tennis"])
        #expect(line { $0.types = [.yoga, .tennis, .football, .padel] }.parts == ["Football, Tennis +2"])
    }

    @Test func theRadiusIsSaidOnlyAwayFromTheDefault() {
        #expect(line { $0.maxDistanceMeters = 25_000 }.parts == ["25 km"])
        #expect(line { $0.maxDistanceMeters = nil }.parts == ["Anywhere"])
        #expect(line { $0.maxDistanceMeters = AppConfig.Events.defaultFilterRadiusMeters }.parts.isEmpty)
    }

    @Test func everyCriterionIsOnePartInTheSheetsOrder() {
        let calendar = Calendar(identifier: .gregorian)
        let first = calendar.date(from: DateComponents(year: 2027, month: 3, day: 5))!
        let last = calendar.date(from: DateComponents(year: 2027, month: 3, day: 9))!
        let all = line {
            $0.types = [.football]
            $0.maxDistanceMeters = 50_000
            $0.minAttendees = 10
            $0.timesOfDay = [.evening, .morning]
            $0.skillLevel = .beginner
            $0.dateWindow = .days(from: first, to: last, calendar: calendar)
            $0.openSpotsOnly = true
        }

        #expect(all.parts.count == 7)
        #expect(all.parts.prefix(5) == ["Football", "50 km", "10+ joined", "Morning, Evening", "Beginner"])
        #expect(all.parts[5].contains("5") && all.parts[5].contains("9"), "the first and the last day")
        #expect(all.parts[6] == "Open spots only")
        #expect(all.text.hasPrefix("Football · 50 km · 10+ joined"))
    }

    /// Where the section's words wrap, the dot between two criteria ends a line and never starts one: the space
    /// before it does not break, the one after it does.
    @Test func theDotBetweenTwoCriteriaStaysWithTheOneBeforeIt() {
        let text = line {
            $0.types = [.football]
            $0.minAttendees = 10
            $0.openSpotsOnly = true
        }.text

        #expect(AppBranding.Events.Filter.wrapping(text) == "Football\u{00A0}· 10+ joined\u{00A0}· Open spots only")
        #expect(AppBranding.Events.Filter.wrapping("Football") == "Football", "one criterion has no dot")
    }

    /// The button counts the criteria and the line names them: each one alone is one of both.
    @Test func eachCriterionAloneIsCountedOnceAndNamedOnce() {
        let day = Date(timeIntervalSince1970: 1_800_000_000)
        let single: [(inout EventFilter) -> Void] = [
            { $0.types = [.tennis] },
            { $0.maxDistanceMeters = nil },
            { $0.minAttendees = 4 },
            { $0.timesOfDay = [.morning] },
            { $0.skillLevel = .advanced },
            { $0.dateWindow = .days(from: day, to: day, calendar: Calendar(identifier: .gregorian)) },
            { $0.openSpotsOnly = true }
        ]
        for (index, change) in single.enumerated() {
            var filter = EventFilter()
            change(&filter)
            #expect(filter.activeCount == 1, "criterion \(index) is counted once")
            #expect(EventFilterLine(filter, locale: locale).parts.count == 1, "criterion \(index) is named once")
        }
    }
}
