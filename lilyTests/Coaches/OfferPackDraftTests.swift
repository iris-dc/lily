import Foundation
import Testing
@testable import lily

/// The packs of an offer as its editor fills them: what keeps them from being saved, the packs the offer stores,
/// how a stored offer's are seeded, and what a row says it saves.
@MainActor
struct OfferPackDraftTests {
    private static let american = Locale(identifier: "en_US")
    private static let german = Locale(identifier: "de_DE")

    /// A lesson for €45 typed on an American device, with the pack rows a test gives it.
    private func makeDraft(price: String = "45", packs: [OfferPackDraft] = []) -> CoachOfferDraft {
        var draft = CoachOfferDraft(currencyCode: "EUR", locale: Self.american, id: "offer-1")
        draft.name = "Lesson"
        draft.priceText = price
        draft.packs = packs
        return draft
    }

    private func row(_ sessions: Int, _ price: String, id: Int = 0) -> OfferPackDraft {
        OfferPackDraft(id: id, sessions: sessions, priceText: price)
    }

    @Test func anOfferWithoutPacksIsStoredAsBefore() {
        let draft = makeDraft()

        #expect(draft.packs.isEmpty && draft.packIssues.isEmpty && draft.storedPacks.isEmpty)
        #expect(draft.offer == CoachOffer.fixture(id: "offer-1", name: "Lesson"))
        #expect(draft.offer?.packs == nil, "no key for packs")
    }

    @Test func theOfferStoresItsPacksSmallestFirstInItsOwnCurrency() {
        let draft = makeDraft(packs: [row(10, "400", id: 0), row(5, "210.5", id: 1)])
        let expected = [OfferPack.fixture(sessions: 5, euros: Decimal(string: "210.5") ?? 0), .fixture(sessions: 10, euros: 400)]

        #expect(draft.packIssues.isEmpty && draft.issues.isEmpty)
        #expect(draft.storedPacks == expected && draft.offer?.packs == expected)
        var zloty = draft
        zloty.currencyCode = "PLN"
        #expect(zloty.offer?.packs?.map(\.price.currencyCode) == ["PLN", "PLN"], "a pack is priced in the offer's currency")
    }

    /// Offer -> draft -> offer -> payload: a stored offer's packs come back as they went in, also typed in a
    /// locale with a decimal comma.
    @Test func aStoredOffersPacksRoundTrip() throws {
        let packs = [OfferPack.fixture(sessions: 5, euros: Decimal(string: "210.5") ?? 0), .fixture(sessions: 10, euros: 400)]
        let stored = CoachOffer.fixture(id: "offer-1", name: "Lesson", packs: packs)

        for locale in [Self.american, Self.german] {
            let draft = CoachOfferDraft(offer: stored, currencyCode: "USD", locale: locale)
            #expect(draft.packs.map(\.sessions) == [5, 10] && draft.packs.map(\.id) == [0, 1])
            #expect(draft.packs.map(\.priceText) == (locale == Self.german ? ["210,5", "400"] : ["210.5", "400"]))
            #expect(draft.offer == stored && draft.packIssues.isEmpty, "\(locale.identifier)")
        }
        let edited = try #require(CoachOfferDraft(offer: stored, currencyCode: "EUR", locale: Self.american).offer)
        var coach = CoachDraft.fixture()
        coach.offers = [edited]
        let payload = try #require(SaveCoachPayload(draft: coach))
        #expect(payload.offers == [stored])
        #expect(CoachDraft(coach: .fixture(offers: [stored])).trimmedOffers == [stored], "the coach's draft keeps them")
    }

    /// A save whose answer was lost is recognised by what the coach then holds, the packs among it.
    @Test func aSavedCoachIsRecognisedWithItsPacks() {
        var draft = CoachDraft.fixture()
        draft.offers = [.fixture(name: "Lesson", packs: [.fixture()])]
        let saved = Coach.fixture().saving(draft, at: AppConfig.Location.mockCenter)
        var without = draft
        without.offers = [.fixture(name: "Lesson")]

        #expect(saved.offers.first?.packs == [.fixture()])
        #expect(draft.matches(saved) && !without.matches(saved))
    }

    /// Two drafts of one offer are equal whatever their rows are numbered, so an editor opened twice is unchanged.
    @Test func aRowsNumberIsNoPartOfWhatThePackIs() {
        #expect(row(5, "210", id: 0) == row(5, "210", id: 7))
        #expect(row(5, "210") != row(5, "200") && row(5, "210") != row(6, "210"))
        #expect(makeDraft(packs: [row(5, "210", id: 0)]) == makeDraft(packs: [row(5, "210", id: 3)]))
        #expect(Set([row(5, "210", id: 0), row(5, "210", id: 1)]).count == 1)
    }

    @Test func eachRuleOfAPackIsAnIssueAndHoldsTheOffer() {
        let broken: [(issue: OfferPackDraft.Issue, packs: [OfferPackDraft])] = [
            (.sessionsOutOfRange, [row(1, "40")]),
            (.sessionsOutOfRange, [row(21, "900")]),
            (.sessionsRepeated, [row(5, "210", id: 0), row(5, "200", id: 1)]),
            (.priceMissing, [row(5, "")]),
            (.priceMissing, [row(5, "  ")]),
            (.priceMissing, [row(5, "0")]),
            (.priceUnreadable, [row(5, "€210")]),
            (.priceUnreadable, [row(5, "210,50")]),
            (.priceOutOfRange, [row(5, "210.555")]),
            (.priceAboveSessions, [row(5, "225.01")]),
        ]
        for (issue, packs) in broken {
            let draft = makeDraft(packs: packs)
            #expect(draft.packIssues == [issue] && draft.offer == nil, "\(issue)")
            #expect(draft.issues.isEmpty, "the offer's own fields are judged apart")
        }
        #expect(makeDraft(packs: [row(2, "90"), row(20, "900", id: 1)]).packIssues.isEmpty, "the ends, at the sessions' price")
    }

    @Test func tooManyPacksAndPacksOnAFreeOfferAreTheListsIssues() {
        let four = (0..<4).map { row($0 + 2, "80", id: $0) }
        #expect(makeDraft(packs: four).packIssues == [.tooManyPacks])
        #expect(makeDraft(price: "", packs: [row(5, "210")]).packIssues == [.offerIsFree])
        #expect(makeDraft(price: "0", packs: [row(5, "210")]).packIssues == [.offerIsFree])
        #expect(makeDraft(price: "", packs: [row(5, "210")]).offer == nil)

        let unreadable = makeDraft(price: "abc", packs: [row(5, "210")])
        #expect(unreadable.issues == [.priceUnreadable] && unreadable.packIssues.isEmpty, "the offer's price is its own")
    }

    /// Each issue is named once, the list's first, then the rows' in their order.
    @Test func severalIssuesStandInOrderEachOnce() {
        let rows = [row(5, "", id: 0), row(5, "abc", id: 1), row(30, "", id: 2), row(6, "50", id: 3)]
        let draft = makeDraft(packs: rows)

        #expect(draft.packIssues == [.tooManyPacks, .priceMissing, .sessionsRepeated, .priceUnreadable, .sessionsOutOfRange])
        #expect(draft.issues(of: rows[0]) == [.priceMissing])
        #expect(draft.issues(of: rows[1]) == [.sessionsRepeated, .priceUnreadable])
        #expect(draft.issues(of: rows[3]).isEmpty && draft.storedPacks.map(\.sessions) == [6])
        #expect(OfferPackDraft.Issue.allCases.count == 8)
    }

    @Test func aNewRowTakesTheFirstUsualSizeNoOtherRowHas() {
        var draft = makeDraft()
        #expect(draft.canAddPack)
        draft.addPack()
        draft.addPack()
        #expect(draft.packs.map(\.sessions) == [5, 10] && draft.packs.map(\.id) == [0, 1])
        #expect(draft.packs.allSatisfy { $0.priceText.isEmpty } && draft.packIssues == [.priceMissing])

        draft.removePack(id: 0)
        draft.addPack()
        draft.addPack()
        #expect(draft.packs.map(\.sessions) == [10, 5, 20] && draft.packs.map(\.id) == [1, 2, 3] && !draft.canAddPack)
        draft.addPack()
        #expect(draft.packs.count == 3, "a full list takes no more")

        var taken = makeDraft(packs: [row(5, "1", id: 0), row(10, "1", id: 1)])
        taken.packs[0].sessions = 20
        taken.addPack()
        #expect(taken.packs.last?.sessions == 5)
        var free = makeDraft(price: "")
        free.addPack()
        #expect(!free.canAddPack && free.packs.isEmpty, "only an offer with a price has packs")
    }

    @Test func aRowSaysWhatItSaves() {
        let draft = makeDraft(packs: [row(5, "210"), row(10, "450", id: 1), row(5, "", id: 2), row(5, "abc", id: 3)])

        #expect(draft.saving(with: draft.packs[0]) == 6 && draft.saving(with: draft.packs[1]) == nil)
        #expect(draft.saving(with: draft.packs[2]) == nil && draft.saving(with: draft.packs[3]) == nil)
        #expect(makeDraft(price: "", packs: [row(5, "210")]).saving(with: row(5, "210")) == nil)
        #expect(draft.amount(of: draft.packs[0]) == 210 && draft.amount(of: draft.packs[3]) == nil)
    }
}
