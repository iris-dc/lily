import Foundation
import Testing
@testable import lily

/// The reminder cards' time line ("Today, 12:00 · in 1 hour"), judged against the given `now`, never the wall clock,
/// and worded in the app's language, never the calendar's. A 24-hour region, because `.shortened` puts a narrow
/// no-break space before AM/PM that no literal here could show.
@MainActor
struct InboxTimeCaptionTests {
    /// A calendar that speaks a third language, as the system's does when the app's language is picked in Settings.
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.locale = Locale(identifier: "pl_PL")
        return calendar
    }()
    private static let now = calendar.date(from: DateComponents(year: 2026, month: 3, day: 10, hour: 11))!

    private func reading<Value>(in language: AppLanguage, _ work: () -> Value) -> Value {
        let context = AppLocale.Context(language: language, current: { Locale(identifier: "en_GB") })
        return AppLocale.$scoped.withValue(context, operation: work)
    }

    private func caption(for game: Date, now: Date, in language: AppLanguage = .english) -> String {
        reading(in: language) { InboxTimeCaption.text(for: game, now: now, calendar: Self.calendar) }
    }

    @Test func theCountdownFollowsTheGivenNow() {
        let game = Self.now.addingTimeInterval(3_600)

        #expect(caption(for: game, now: Self.now) == "Today, 12:00 · in 1 hour")
        #expect(caption(for: game, now: Self.now.addingTimeInterval(3 * 3_600)) == "Today, 12:00 · 2 hours ago")
    }

    @Test func aGameOfYesterdayReadsYesterdayInBothParts() {
        let game = Self.now.addingTimeInterval(-25 * 3_600)

        #expect(caption(for: game, now: Self.now) == "Yesterday, 10:00 · yesterday")
    }

    @Test func aFartherGameNamesTheDateAndCountsTheDays() {
        let game = Self.now.addingTimeInterval(3 * 86_400)

        let expected = reading(in: .english) {
            let day = ChatDayLabel.text(for: game, now: Self.now, calendar: Self.calendar)
            return AppBranding.Groups.caption([AppBranding.Inbox.dayAndTime(day: day, time: "11:00"), "in 3 days"])
        }
        #expect(caption(for: game, now: Self.now) == expected)
    }

    @Test func theWholeLineIsInTheAppsLanguage() {
        let soon = Self.now.addingTimeInterval(59 * 60)
        let tomorrow = Self.now.addingTimeInterval(17 * 3_600)

        #expect(caption(for: soon, now: Self.now, in: .russian) == "Сегодня, 11:59 · через 59 минут")
        #expect(caption(for: tomorrow, now: Self.now, in: .russian).hasSuffix(", 4:00 · через 17 часов"))
        #expect(caption(for: soon, now: Self.now, in: .polish) == "Dzisiaj, 11:59 · za 59 minut")
    }

    /// The cards pass no calendar: the system's, whose locale is the phone's language, decides the day and the zone
    /// and none of the words.
    @Test func aCardOnTheSystemsCalendarIsWordedInTheAppsLanguage() {
        let game = Self.now.addingTimeInterval(3_600)
        let reminder = ReminderPayload(eventId: "e1", title: "Sunset 5-a-side", locationName: "Pitch 2", startsAt: game)

        let line = reading(in: .russian) { reminder.startsAtCaption(now: Self.now) }

        #expect(line.hasSuffix("через 1 час"), "the line reads \(line)")
    }
}
