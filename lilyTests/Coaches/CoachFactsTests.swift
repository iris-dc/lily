import Foundation
import Testing
@testable import lily

/// How a coach's card and page word the price, the length and the next free start.
struct CoachFactsTests {
    /// Sunday 6 December 2026, 10:00 in Berlin.
    private static let now = CoachTime.instant("2026-12-06", "10:00")
    private static var berlin: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        return calendar
    }

    private static func text(_ date: Date, _ style: Date.FormatStyle) -> String {
        var style = style
        style.timeZone = CoachTime.berlin
        return AppBranding.Coaches.Find.nextFree(date.formatted(style))
    }

    /// "from" only where there is something dearer to choose.
    @Test func thePriceLineNamesTheCheapestOffer() {
        let several = Coach.fixture(offers: [.fixture(id: "a", euros: 45), .fixture(id: "b", euros: 30)])
        let one = Coach.fixture(offers: [.fixture(euros: 25)])
        let cheapest = Price(amount: 30, currencyCode: "EUR").text

        #expect(several.priceLine == AppBranding.Coaches.Find.from(cheapest))
        #expect(one.priceLine == Price(amount: 25, currencyCode: "EUR").text)
        #expect(Coach.fixture(offers: [.fixture(euros: nil)]).priceLine == AppBranding.Events.free)
        #expect(Coach.fixture(offers: []).priceLine == nil)
    }

    /// A free trial beside paid lessons: the line names both, never "from Free".
    @Test func aFreeOfferBesidePricedOnesIsNamedBesideThem() {
        let free = CoachOffer.fixture(id: "trial", euros: nil)
        let trialAndOne = Coach.fixture(offers: [free, .fixture(id: "a", euros: 45)])
        let trialAndTwo = Coach.fixture(offers: [.fixture(id: "a", euros: 45), free, .fixture(id: "b", euros: 30)])
        let (lesson, cheapest) = (Price(amount: 45, currencyCode: "EUR").text, Price(amount: 30, currencyCode: "EUR").text)

        #expect(trialAndOne.priceLine == "\(AppBranding.Events.free) · \(lesson)")
        #expect(trialAndTwo.priceLine == "\(AppBranding.Events.free) · \(AppBranding.Coaches.Find.from(cheapest))")
        #expect(trialAndTwo.priceLine?.contains(AppBranding.Coaches.Find.from(AppBranding.Events.free)) == false)
    }

    @Test func anOfferSaysItsPriceAndItsLength() {
        #expect(CoachOffer.fixture(euros: 45).priceText == Price(amount: 45, currencyCode: "EUR").text)
        #expect(CoachOffer.fixture(euros: nil).priceText == AppBranding.Events.free)
        #expect(CoachOffer.fixture(minutes: 90).lengthText.contains("90"))
    }

    /// The weekday alone names a start inside the coming week; the same weekday a week on carries its date.
    @Test func theNextFreeStartIsNamedByItsWeekdayWithinTheWeek() {
        let tuesday = CoachTime.instant("2026-12-08", "18:00")
        let saturday = CoachTime.instant("2026-12-12", "23:30")
        let nextSunday = CoachTime.instant("2026-12-13", "09:00")

        let soon = Coach.fixture(nextFreeAt: tuesday).nextFreeLine(now: Self.now, calendar: Self.berlin)
        let edge = Coach.fixture(nextFreeAt: saturday).nextFreeLine(now: Self.now, calendar: Self.berlin)
        let later = Coach.fixture(nextFreeAt: nextSunday).nextFreeLine(now: Self.now, calendar: Self.berlin)

        #expect(soon == Self.text(tuesday, LilyTheme.DateStyles.weekdayTime))
        #expect(edge == Self.text(saturday, LilyTheme.DateStyles.weekdayTime))
        #expect(later == Self.text(nextSunday, LilyTheme.DateStyles.dayTime))
        #expect(later != Self.text(nextSunday, LilyTheme.DateStyles.weekdayTime), "the two forms differ")
    }

    /// The stored name is a snapshot; the card, the hero and the page's title all read this one.
    @Test func aDeletedCoachIsShownAsTheDeletedUser() {
        #expect(Coach.fixture().shownName == "Marta Kowalska")
        #expect(Coach.fixture(deleted: false).shownName == "Marta Kowalska")
        #expect(Coach.fixture(deleted: true).shownName == AppBranding.DeletedUser.name)
    }

    @Test func aCoachWithNoFreeStartSaysSo() {
        #expect(Coach.fixture().nextFreeLine(now: Self.now) == AppBranding.Coaches.Find.noFreeTime)
    }

    /// The chips start on the calendar's first weekday and carry ISO numbers.
    @Test func theWeekStartsWhereTheCalendarSaysAndCountsFromMonday() {
        var mondayFirst = Calendar(identifier: .gregorian)
        mondayFirst.firstWeekday = 2
        var sundayFirst = Calendar(identifier: .gregorian)
        sundayFirst.firstWeekday = 1

        #expect(CoachWeekdays.ordered(calendar: mondayFirst) == [1, 2, 3, 4, 5, 6, 7])
        #expect(CoachWeekdays.ordered(calendar: sundayFirst) == [7, 1, 2, 3, 4, 5, 6])
    }

    @Test func aWeekdayIsNamedInTheLanguageAsked() {
        let english = Locale(identifier: "en_US")

        #expect(CoachWeekdays.shortName(1, locale: english) == "Mon")
        #expect(CoachWeekdays.shortName(7, locale: english) == "Sun")
        #expect(CoachWeekdays.shortName(3, locale: Locale(identifier: "pl_PL")) != CoachWeekdays.shortName(3, locale: english))
    }
}
