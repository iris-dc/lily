import Foundation
import Testing
@testable import lily

/// What a session taken from a pack says where its price would stand, on its card and on its page's header, and
/// how an offer's packs are worded on a coach's page and on the sheet that asks for one.
@MainActor
struct SessionPackLineTests {
    private typealias Copy = AppBranding.Coaches.PlayerPacks

    private func euros(_ amount: Decimal) -> String {
        Price(amount: amount, currencyCode: "EUR").text
    }

    private func percent(_ value: Decimal) -> String {
        (value / 100).formatted(.percent.locale(AppLocale.locale))
    }

    /// The pack's line takes the price's place on a line of its own, worded for the side that reads it and kept
    /// to that line; the offer's line then names the offer and its length alone. A session asked for by itself
    /// keeps the line it had.
    @Test func aSessionTakenFromAPackSaysSoWhereItsPriceWouldStand() {
        let alone = Booking.fixture()
        let taken = alone.takenFromPack(id: "p1", sessions: 5)
        let (yours, theirs) = ("From your pack of 5".unbroken, "From a pack of 5".unbroken)

        #expect(alone.packLine(for: .booker) == nil && alone.packLine(for: .coach) == nil)
        #expect(alone.offerFact == alone.offerLine)
        #expect(taken.packLine(for: .booker) == yours && taken.packLine(for: .coach) == theirs)
        #expect(taken.packLine(for: .unknown("operator")) == yours, "an unnamed side reads as the booker's")
        #expect(taken.packLine(for: .booker)?.contains(" ") == false, "no space to break at")
        #expect(taken.packLine(for: .coach)?.contains("pack\u{00A0}of\u{00A0}5") == true)

        let facts = taken.offerFact.components(separatedBy: AppBranding.Events.captionSeparator)
        #expect(facts.count == 2 && facts.first == "Private lesson")
        #expect(facts.last?.contains("60") == true && facts.last?.contains(" ") == false)
        #expect(!taken.offerFact.contains(euros(45)) && !taken.offerFact.contains(yours),
                "the pack's line stands in the price's place, on a line of its own")
    }

    /// "Pack of 5 · €210 · save 6%": the saving is whole percent, rounded down, and left out where there is
    /// none; the sheet says the same pack as sessions for a price, in the words every screen has for a pack's
    /// terms, with the price on one line.
    @Test func anOffersPacksAreWordedWithTheirPriceAndWhatTheySave() {
        let five = OfferPack.fixture()
        let ten = OfferPack.fixture(sessions: 10, euros: 400)
        let atPar = OfferPack.fixture(sessions: 2, euros: 90)
        let lesson = CoachOffer.fixture(packs: [five, ten])

        #expect(lesson.listedPacks == [five, ten] && CoachOffer.fixture().listedPacks.isEmpty)
        #expect(lesson.savingPercentText(with: five) == percent(6) && lesson.savingPercentText(with: ten) == percent(11))
        #expect(lesson.packRowLine(five) == AppBranding.Groups.caption(["Pack of 5", euros(210), Copy.saving(percent(6))]))
        #expect(lesson.packRowLine(ten) == AppBranding.Groups.caption([Copy.packOf(10), euros(400), Copy.saving(percent(11))]))
        #expect(lesson.savingPercentText(with: atPar) == nil)
        #expect(lesson.packRowLine(atPar) == AppBranding.Groups.caption([Copy.packOf(2), euros(90)]))
        #expect(five.termsLine == Copy.sessionsFor(5, price: euros(210).unbroken) && five.termsLine.hasPrefix("5 sessions for"))
        #expect(five.termsLine.hasSuffix(euros(210).unbroken) && !euros(210).unbroken.contains(" "))
        #expect(OfferPack.termsLine(sessions: 5, price: five.price) == five.termsLine, "a row that names both says the same")
        #expect(OfferPack.termsLine(sessions: 1, price: nil) == "1 session")
        #expect(OfferPack.termsLine(sessions: nil, price: five.price) == euros(210).unbroken)
        #expect(OfferPack.termsLine(sessions: nil, price: nil) == nil)
    }
}
