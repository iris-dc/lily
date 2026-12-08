import Foundation
import Testing
@testable import lily

/// How the coach's screens word weekdays, hours, a length and how long ago something happened: in a named language,
/// whatever the machine is set to.
@MainActor
struct CoachHoursFormatTests {
    /// `nonisolated`: read as a default argument off the actor.
    nonisolated private static let british = Locale(identifier: "en_GB")
    private static let american = Locale(identifier: "en_US")
    private static let russian = Locale(identifier: "ru_RU")
    /// What stands between the two ends of a run, the dash with the spaces the copy gives it.
    private static let dash = AppBranding.Coaches.Hours.rangeSeparator

    private func format(_ locale: Locale = british, in zone: TimeZone = CoachTime.berlin) -> SessionTimeFormat {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        calendar.firstWeekday = 2
        return SessionTimeFormat(locale: locale, calendar: calendar)
    }

    /// Three days in a row or more are named by their ends; fewer are listed.
    @Test func weekdaysReadAsRunsAndLists() {
        let dash = Self.dash

        #expect(format().weekdays([1, 2, 3, 4, 5]) == "Mon\(dash)Fri")
        #expect(format().weekdays([6, 7]) == "Sat, Sun", "two days in a row are listed")
        #expect(format().weekdays([1, 2, 3, 6]) == "Mon\(dash)Wed, Sat")
        #expect(format().weekdays([6, 3, 1, 2, 1]) == "Mon\(dash)Wed, Sat", "unsorted and named twice reads the same")
        #expect(format().weekdays([1, 2, 4, 5]) == "Mon, Tue, Thu, Fri")
        #expect(format().weekdays([1, 2, 3, 4, 5, 6, 7]) == "Mon\(dash)Sun" && format().weekdays([3]) == "Wed")
        #expect(format().weekdays([]).isEmpty && dash.contains("–"))
    }

    /// A rule's hours are worded as a session's are, by the system's own interval format, and are times of day:
    /// the same in every zone.
    @Test func aRulesHoursReadAsASessionsDo() {
        let working = WeeklyHours.fixture(days: [1, 2, 3, 4, 5], from: 8, to: 17)
        let hours = format().hours(from: working.from, to: working.to)

        #expect(hours.hasPrefix("08:00") && hours.hasSuffix("17:00"))
        #expect(format(in: CoachTime.newYork).hours(from: working.from, to: working.to) == hours)
        #expect(format(Self.american).hours(from: working.from, to: working.to).contains("5:00"))
    }

    /// A rule may close at midnight; its hours still read as two times of day, never as two dates.
    @Test func hoursThatCloseAtMidnightStillReadAsTimesOfDay() {
        let late = format().hours(from: CoachTime.time("18:00"), to: .endOfDay)

        #expect(late.hasPrefix("18:00") && late.hasSuffix("00:00") && !late.contains("2001"))
    }

    /// A rule's times are times of day, not instants: the same in every zone, on the locale's own clock.
    @Test func aTimeOfDayReadsOnTheLocalesClock() {
        let halfPastFive = CoachTime.time("17:30")
        #expect(format().clock(CoachTime.time("08:00")) == "08:00" && format().clock(halfPastFive) == "17:30")
        #expect(format(in: CoachTime.newYork).clock(halfPastFive) == "17:30", "whatever zone the device is in")
        #expect(format().clock(.endOfDay) == "00:00", "the end of the day reads as midnight")

        let twelve = format(Self.american).clock(halfPastFive)
        #expect(twelve.hasPrefix("5:30") && twelve.hasSuffix("PM"))
        let midnight = format(Self.american).clock(.endOfDay)
        #expect(midnight.hasPrefix("12:00") && midnight.hasSuffix("AM"))
    }

    /// The offer's slider spells a length as every other surface words an offer's: in minutes.
    @Test func theSlidersLengthReadsAsAnOffersDoes() {
        let lengths = [15, 60, 105, 240]

        for minutes in lengths {
            let spelled = CoachOffer.lengthText(minutes: minutes)
            #expect(spelled == CoachOffer.fixture(minutes: minutes).lengthText)
            #expect(spelled.contains(String(minutes)))
        }
    }

    /// A request the two clocks disagree about by a moment reads as made just now, never as one still to come.
    @Test func howLongAgoNeverPointsAhead() {
        let now = CoachTime.instant("2026-12-08", "12:00")
        let twoHours = format().ago(now - 2 * .hour, relativeTo: now)
        let ahead = format().ago(now + 5 * .minute, relativeTo: now)

        #expect(twoHours.contains("2") && twoHours.contains("ago"))
        #expect(format().ago(now - 3 * .day, relativeTo: now).contains("3"))
        #expect(ahead == format().ago(now, relativeTo: now) && !ahead.contains("5"))
        #expect(ahead == "now", "this moment has a name; it is never worded as zero seconds to come")
        #expect(format().ago(now - .day, relativeTo: now) == "yesterday")
    }

    /// English words its phrase round an ordinal; every other language round the plain number.
    @Test func anOrdinalIsEnglishOnly() {
        #expect(format().ordinal(1) == "1st" && format().ordinal(2) == "2nd" && format().ordinal(3) == "3rd")
        #expect(format().ordinal(11) == "11th" && format(Self.american).ordinal(22) == "22nd")
        #expect(format(Self.russian).ordinal(3) == "3")
    }
}
