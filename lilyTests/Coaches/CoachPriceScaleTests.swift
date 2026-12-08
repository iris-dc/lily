import Foundation
import Testing
@testable import lily

/// The price slider is cut to the prices on the list, in the user's currency.
struct CoachPriceScaleTests {
    private static func coach(_ id: String, euros: [Decimal?]) -> Coach {
        .fixture(id: id, offers: euros.enumerated().map { .fixture(id: "\(id)-\($0.offset)", euros: $0.element) })
    }

    /// From the cheapest to the dearest "from" price: the dearer offers of a coach do not widen it.
    @Test func itSpansTheCheapestOffersOfTheCoachesOnTheList() throws {
        let coaches = [Self.coach("a", euros: [45, 60, 30]), Self.coach("b", euros: [35]), Self.coach("c", euros: [25])]

        let scale = try #require(CoachPriceScale(coaches: coaches, currencyCode: "EUR"))

        #expect(scale.range == 25...35 && scale.step == 1 && scale.currencyCode == "EUR")
    }

    /// The smallest step that keeps the stops at or under the cap, the ends rounded outwards to it.
    @Test func aWideSpreadMovesInLargerSteps() throws {
        let coaches = [Self.coach("a", euros: [22]), Self.coach("b", euros: [148])]

        let scale = try #require(CoachPriceScale(coaches: coaches, currencyCode: "EUR"))

        #expect(scale.step == 10 && scale.range == 20...150)
        #expect((scale.range.upperBound - scale.range.lowerBound) / scale.step <= Double(AppConfig.Coaches.Filter.maxPriceStops))
    }

    /// Nothing to span only where the list holds no price in the currency and no cap is set in it.
    @Test func thereIsNoScaleWithoutAPriceInTheCurrency() {
        let free = Self.coach("free", euros: [nil])
        let one = Self.coach("one", euros: [40])

        #expect(CoachPriceScale(coaches: [], currencyCode: "EUR") == nil)
        #expect(CoachPriceScale(coaches: [free], currencyCode: "EUR") == nil, "a free offer is no price")
        #expect(CoachPriceScale(coaches: [one, Self.coach("two", euros: [50])], currencyCode: "PLN") == nil)
    }

    /// A list at one price (a sport with one coach) still gets a slider that moves: from nothing up to it.
    @Test func aListAtOnePriceRunsFromNothingUpToIt() throws {
        let one = Self.coach("one", euros: [40])

        let scale = try #require(CoachPriceScale(coaches: [one, Self.coach("same", euros: [40])], currencyCode: "EUR"))

        #expect(scale.range == 0...40 && scale.step == 5)
        #expect(scale.cap(at: 40) == nil && scale.cap(at: 20) == Price(amount: 20, currencyCode: "EUR"))
    }

    /// A cap set over one list stays on the scale of the next, so the slider can still show and move it.
    @Test func aCapInForceIsAlwaysOnTheScale() throws {
        let cap = Price(amount: 30, currencyCode: "EUR")
        let dearer = [Self.coach("a", euros: [45]), Self.coach("b", euros: [60])]

        let scale = try #require(CoachPriceScale(coaches: dearer, currencyCode: "EUR", cap: cap))
        #expect(scale.range == 30...60 && scale.position(of: cap) == 30)

        let alone = try #require(CoachPriceScale(coaches: [], currencyCode: "EUR", cap: cap))
        #expect(alone.range == 0...30, "a cap over a list without prices can still be lifted on its slider")
        #expect(CoachPriceScale(coaches: [], currencyCode: "PLN", cap: cap) == nil, "a cap in another currency is none")
    }

    /// The far end stands for any price; a cap from another currency has no place on this slider.
    @Test func theFarEndIsAnyPrice() throws {
        let scale = try #require(CoachPriceScale(coaches: [Self.coach("a", euros: [25]), Self.coach("b", euros: [40])],
                                                 currencyCode: "EUR"))

        #expect(scale.cap(at: 40) == nil && scale.position(of: nil) == 40)
        #expect(scale.cap(at: 30) == Price(amount: 30, currencyCode: "EUR"))
        #expect(scale.position(of: Price(amount: 30, currencyCode: "EUR")) == 30)
        #expect(scale.position(of: Price(amount: 10, currencyCode: "EUR")) == 25, "a cap under the range stands at its near end")
        #expect(scale.position(of: Price(amount: 30, currencyCode: "PLN")) == 40)
    }
}

/// What Find shows for what it holds, and which panes the root offers.
struct CoachFindStateTests {
    private static func state(isWaiting: Bool = false,
                              loadFailed: Bool = false,
                              hasCoaches: Bool = true,
                              hasVisibleCoaches: Bool = false,
                              isNarrowed: Bool = false) -> CoachFindState {
        .resolve(isWaiting: isWaiting,
                 loadFailed: loadFailed,
                 hasCoaches: hasCoaches,
                 hasVisibleCoaches: hasVisibleCoaches,
                 isNarrowed: isNarrowed)
    }

    /// Held content wins: a reload, a failed one included, never takes the cards away.
    @Test func coachesToShowAreShownWhateverElseIsTrue() {
        #expect(Self.state(hasVisibleCoaches: true) == .list)
        #expect(Self.state(isWaiting: true, hasVisibleCoaches: true) == .list)
        #expect(Self.state(loadFailed: true, hasVisibleCoaches: true) == .list)
    }

    @Test func nothingToShowWhileAnAnswerIsOutIsLoading() {
        #expect(Self.state(isWaiting: true, hasCoaches: false) == .loading)
        #expect(Self.state(isWaiting: true, isNarrowed: true) == .loading, "what the filter hides is no verdict yet")
    }

    /// Coaches the filter hides are still content, so the way out is the filter's, not a retry.
    @Test func aFailedLoadIsShownOnlyOverNothing() {
        #expect(Self.state(loadFailed: true, hasCoaches: false) == .failed)
        #expect(Self.state(loadFailed: true, hasCoaches: true, isNarrowed: true) == .nothingMatches)
    }

    @Test func nobodyListedIsEmptyAndEverybodyHiddenIsNothingMatches() {
        #expect(Self.state(hasCoaches: false) == .empty)
        #expect(Self.state(hasCoaches: true, isNarrowed: true) == .nothingMatches)
        #expect(Self.state(hasCoaches: false, isNarrowed: true) == .nothingMatches)
    }

    /// Find and My sessions are anyone's, a guest's too: My sessions asks a guest to sign in.
    @Test func findAndMySessionsAreOfferedToEveryone() {
        #expect(CoachesSegment.offered(isCoach: false) == [.find, .mySessions])
        #expect(CoachesSegment.offered(isCoach: true).prefix(2) == [.find, .mySessions])
        #expect(CoachesSegment.find.title == AppBranding.Coaches.findSegment)
        #expect(CoachesSegment.mySessions.title == AppBranding.Coaches.mySessionsSegment)
    }

    /// Coaching is a coach's alone, and stands after the two panes everyone has.
    @Test func coachingIsOfferedOnlyToACoachAfterMySessions() {
        #expect(CoachesSegment.offered(isCoach: true) == [.find, .mySessions, .coaching])
        #expect(!CoachesSegment.offered(isCoach: false).contains(.coaching))
        #expect(CoachesSegment.coaching.title == AppBranding.Coaches.coachingSegment)
    }
}
