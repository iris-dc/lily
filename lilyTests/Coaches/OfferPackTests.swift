import Foundation
import Testing
@testable import lily

/// What a pack saves against its sessions one by one, and the backend's rules for the packs an offer lists,
/// judged on the offer as it is stored.
struct OfferPackTests {
    private let lesson = CoachOffer.fixture()

    /// The saving is the whole percent, rounded down, so it never promises more than the pack gives.
    /// Less than one percent, the sessions' own price and anything dearer save nothing worth saying.
    @Test func aPackSavesTheWholePercentOfItsSessionsOneByOne() {
        let examples: [(pack: OfferPack, percent: Int?)] = [
            (.fixture(sessions: 5, euros: 210), 6), (.fixture(sessions: 10, euros: 400), 11),
            (.fixture(sessions: 5, euros: 180), 20), (.fixture(sessions: 2, euros: 81), 10),
            (.fixture(sessions: 20, euros: 450), 50), (.fixture(sessions: 3, euros: 134), nil),
            (.fixture(sessions: 5, euros: 225), nil), (.fixture(sessions: 5, euros: 226), nil),
        ]
        for example in examples {
            let saving = lesson.saving(with: example.pack)
            #expect(saving == example.percent, "\(example.pack.sessions) sessions for \(example.pack.price.amount)")
        }
    }

    @Test func aFreeOfferHasNothingToSaveAgainst() {
        let free = CoachOffer.fixture(euros: nil)
        #expect(free.saving(with: .fixture()) == nil && free.priceOneByOne(of: .fixture()) == nil)
        #expect(lesson.priceOneByOne(of: .fixture(sessions: 10)) == 450)
        #expect(CoachOffer.fixture(euros: 0).saving(with: .fixture()) == nil, "a price of nothing is free")
    }

    /// A fraction of a cent does not turn a saving of ten percent into nine.
    @Test func anExactPercentStaysExact() {
        let odd = CoachOffer.fixture(euros: Decimal(string: "33.30"))
        #expect(odd.saving(with: .fixture(sessions: 3, euros: Decimal(string: "89.91") ?? 0)) == 10)
        #expect(odd.saving(with: .fixture(sessions: 3, euros: Decimal(string: "66.60") ?? 0)) == 33)
    }

    @Test func anOfferListsAPackOnlyExactly() {
        let offer = CoachOffer.fixture(packs: [.fixture(sessions: 5, euros: 210)])
        #expect(offer.lists(.fixture(sessions: 5, euros: 210)))
        #expect(!offer.lists(.fixture(sessions: 5, euros: 200)) && !offer.lists(.fixture(sessions: 10, euros: 210)))
        #expect(!lesson.lists(.fixture()) && lesson.listedPacks.isEmpty)
    }

    /// Up to three, each count once, between two and twenty sessions, priced above nothing in the offer's
    /// currency and no dearer than the sessions one by one; only an offer with a price has any.
    @Test func theOffersPacksKeepTheBackendsRules() {
        let valid: [[OfferPack]] = [[], [.fixture()], [.fixture(sessions: 2, euros: 90), .fixture(sessions: 20, euros: 900)],
                                    [.fixture(sessions: 5, euros: 210), .fixture(sessions: 10, euros: 400),
                                     .fixture(sessions: 20, euros: 700)]]
        for packs in valid {
            #expect(CoachOffer.fixture(packs: packs).hasValidPacks, "\(packs.map(\.sessions))")
        }
        let dollars = OfferPack(sessions: 5, price: Price(amount: 200, currencyCode: "USD"))
        let fraction = OfferPack.fixture(sessions: 5, euros: Decimal(string: "199.999") ?? 0)
        let broken: [(reason: String, packs: [OfferPack])] = [
            ("four packs", [2, 3, 4, 5].map { OfferPack.fixture(sessions: $0, euros: 80) }),
            ("one session", [.fixture(sessions: 1, euros: 40)]),
            ("twenty-one sessions", [.fixture(sessions: 21, euros: 900)]),
            ("a count twice", [.fixture(sessions: 5, euros: 210), .fixture(sessions: 5, euros: 200)]),
            ("a price of nothing", [.fixture(sessions: 5, euros: 0)]),
            ("dearer than one by one", [.fixture(sessions: 5, euros: 226)]),
            ("another currency", [dollars]),
            ("a third decimal", [fraction]),
        ]
        for (reason, packs) in broken {
            #expect(!CoachOffer.fixture(packs: packs).hasValidPacks, "\(reason)")
        }
        #expect(!CoachOffer.fixture(euros: nil, packs: [.fixture()]).hasValidPacks, "a free offer has no packs")
        #expect(CoachOffer.fixture(packs: [.fixture(sessions: 5, euros: 225)]).hasValidPacks, "as dear as one by one is allowed")
    }

    /// The packs are no part of what a session request agreed to: the offer's length and price are.
    @Test func packsAreNoTermOfASessionRequest() {
        let withPacks = CoachOffer.fixture(packs: [.fixture()])
        #expect(lesson.hasSameTerms(as: withPacks) && BookingRequest.fixture(offer: lesson).agrees(with: withPacks))
        #expect(lesson != withPacks)
    }
}
