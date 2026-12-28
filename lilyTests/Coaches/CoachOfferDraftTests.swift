import Foundation
import Testing
@testable import lily

/// One offer as its editor fills it: what keeps it from being saved, the offer it stores, how a stored one is
/// seeded, and how the slider reads a length.
@MainActor
struct CoachOfferDraftTests {
    private static let american = Locale(identifier: "en_US")
    private static let german = Locale(identifier: "de_DE")

    /// A draft that passes, typed on an American device, under a fixed id.
    private func makeDraft(name: String = "Lesson", price: String = "", currency: String = "EUR") -> CoachOfferDraft {
        var draft = CoachOfferDraft(currencyCode: currency, locale: Self.american, id: "offer-1")
        draft.name = name
        draft.priceText = price
        return draft
    }

    @Test func aNewOfferIsAnHourInTheUsersCurrencyWithNothingTyped() {
        let draft = CoachOfferDraft(currencyCode: "PLN", locale: Self.american)

        #expect(draft.name.isEmpty && draft.priceText.isEmpty && draft.minutes == 60 && draft.currencyCode == "PLN")
        #expect(draft.issues == [.nameMissing] && draft.offer == nil && draft.isFree)
        #expect(TestFixtures.isBackendEventId(draft.id) && draft.id != CoachOfferDraft(currencyCode: "PLN").id)
    }

    /// The backend counts UTF-16 units, so an emoji counts two here as well.
    @Test func theNameMustBeThereAndFitSixtyUnits() {
        let emoji = String(repeating: "🎾", count: 30)

        #expect(makeDraft(name: "  ").issues == [.nameMissing])
        #expect(makeDraft(name: String(repeating: "n", count: 60)).issues.isEmpty)
        #expect(makeDraft(name: String(repeating: "n", count: 61)).issues == [.nameTooLong])
        #expect(makeDraft(name: emoji).issues.isEmpty, "thirty emoji are sixty units")
        #expect(makeDraft(name: emoji + "n").issues == [.nameTooLong], "31 characters, 61 units")
        #expect(makeDraft(name: "  " + String(repeating: "n", count: 60) + "  ").issues.isEmpty, "judged trimmed")
    }

    /// Text that is no number in the draft's locale holds the offer rather than making it free or misreading it.
    @Test(arguments: ["abc", "€5", "5,500", "-1"])
    func aPriceTheFieldCannotReadHoldsTheOffer(text: String) {
        let draft = makeDraft(price: text)

        #expect(draft.issues == [.priceUnreadable] && draft.amount == nil && draft.offer == nil)
    }

    /// At most seven integer digits and two decimals, as the backend takes a price.
    @Test(arguments: ["10000000", "0.001"])
    func aPriceBeyondTheBackendsLimitsHoldsTheOffer(text: String) {
        let draft = makeDraft(price: text)

        #expect(draft.issues == [.priceOutOfRange] && draft.offer == nil)
    }

    @Test func theOfferIsStoredTrimmedUnderItsIdAndFreeWithoutAPrice() {
        let free = CoachOffer(id: "offer-1", name: "Lesson", minutes: 60)

        #expect(makeDraft(name: "  Lesson ").offer == free)
        #expect(makeDraft(price: "0").offer == free && makeDraft(price: "0").isFree, "zero is free")
        #expect(makeDraft(price: "  ").offer == free, "a blank field is empty, not unreadable")
        #expect(makeDraft(name: "").offer == nil, "nothing is stored while an issue stands")
    }

    @Test func aPriceIsStoredInTheCurrencyPickedBesideIt() {
        var draft = makeDraft(price: "45", currency: "PLN")
        #expect(draft.offer?.price == Price(amount: 45, currencyCode: "PLN") && !draft.isFree)

        draft.currencyCode = "EUR"
        #expect(draft.offer?.price == Price(amount: 45, currencyCode: "EUR"))
    }

    /// The field shows the stored price as the coach's locale writes it, and reads it back unchanged.
    @Test func aStoredOfferSeedsItsPriceInTheDraftsLocaleAndKeepsItsCurrency() {
        let price = Price(amount: Decimal(string: "7.5") ?? 0, currencyCode: "EUR")
        let stored = CoachOffer(id: "offer-9", name: "Extended session", minutes: 90, price: price)

        let draft = CoachOfferDraft(offer: stored, currencyCode: "PLN", locale: Self.german)

        #expect(draft.priceText == "7,5" && draft.currencyCode == "EUR", "a priced offer keeps its own currency")
        #expect(draft.id == "offer-9" && draft.name == "Extended session" && draft.minutes == 90)
        #expect(draft.issues.isEmpty && draft.offer == stored, "untouched, it stores what it was")
    }

    @Test func aFreeStoredOfferTakesTheUsersCurrencyShouldAPriceBeAdded() {
        var draft = CoachOfferDraft(offer: .fixture(euros: nil), currencyCode: "PLN", locale: Self.american)
        #expect(draft.priceText.isEmpty && draft.currencyCode == "PLN" && draft.isFree)

        draft.priceText = "50"
        #expect(draft.offer?.price == Price(amount: 50, currencyCode: "PLN"))
    }

    /// The slider stands on the backend's steps of fifteen minutes, between a quarter of an hour and four hours.
    @Test func theSliderSnapsALengthToItsStepsInsideTheRange() {
        var draft = makeDraft()
        #expect(draft.sliderMinutes == 60)

        draft.sliderMinutes = 89.6
        #expect(draft.minutes == 90 && draft.sliderMinutes == 90)
        draft.minutes = 50
        #expect(draft.sliderMinutes == 45 && draft.offer?.minutes == 45, "a length off the step is stored on it")
        draft.minutes = 53
        #expect(draft.sliderMinutes == 60)
        draft.minutes = 5
        #expect(draft.sliderMinutes == 15 && draft.offer?.minutes == 15)
        draft.minutes = 300
        #expect(draft.sliderMinutes == 240 && draft.offer?.minutes == 240)
    }

    @Test func everyIssueHasALineOfItsOwn() {
        let lines = CoachOfferDraft.Issue.allCases.map(AppBranding.Coaches.Offers.message(for:))

        #expect(lines.allSatisfy { !$0.isEmpty } && Set(lines).count == CoachOfferDraft.Issue.allCases.count)
    }
}
