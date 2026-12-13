import Foundation
import Testing
@testable import lily

/// What the coach's own screens say about an offer's packs: the one line a pack comes to, with what it saves
/// against the sessions one by one, and in the offer's editor what stands under each pack's row and under the
/// list, which rows the editor offers and takes, and how each rule a pack breaks is worded.
@MainActor
struct CoachOfferPackSummaryTests {
    private static let american = Locale(identifier: "en_US")
    private typealias Copy = AppBranding.Coaches.CoachPacks

    /// A lesson for €40 typed on an American device, with the pack rows a test gives it.
    private func makeDraft(price: String = "40", packs: [OfferPackDraft] = []) -> CoachOfferDraft {
        var draft = CoachOfferDraft(currencyCode: "EUR", locale: Self.american, id: "offer-1")
        draft.name = "Lesson"
        draft.priceText = price
        draft.packs = packs
        return draft
    }

    private func row(_ sessions: Int, _ price: String, id: Int = 0) -> OfferPackDraft {
        OfferPackDraft(id: id, sessions: sessions, priceText: price)
    }

    /// A price as a pack's terms say it: on one line.
    private func euros(_ amount: Decimal) -> String {
        Price(amount: amount, currencyCode: "EUR").text.unbroken
    }

    private func percent(_ value: Int) -> String {
        value.formatted(.percent.locale(AppLocale.locale))
    }

    /// "5 sessions for €180 · save 10%": the pack's terms as every screen says them and the whole percent it
    /// saves, in the words a player reads on the coach's page.
    @Test func aStoredOffersPackSaysItsSessionsItsPriceAndWhatItSaves() {
        let packs = [OfferPack.fixture(sessions: 5, euros: 180), .fixture(sessions: 10, euros: 340)]
        let lesson = CoachOffer.fixture(name: "Lesson", euros: 40, packs: packs)

        let summaries = CoachOfferPackSummary.summaries(of: lesson)

        #expect(summaries.map(\.sessions) == [5, 10] && summaries.map(\.saving) == [10, 15])
        #expect(summaries.map(\.id) == [5, 10], "an offer lists one pack per number of sessions")
        #expect(summaries.first?.terms == "5 sessions for \(euros(180))" && summaries.first?.terms == packs[0].termsLine)
        #expect(summaries.first?.line == "5 sessions for \(euros(180)) · save \(percent(10))")
        #expect(summaries.last?.line == "10 sessions for \(euros(340)) · save \(percent(15))")
        #expect(lesson.packRowLine(packs[0]).hasSuffix(" · save \(percent(10))"), "one wording of the saving on both sides")
        #expect(percent(10).contains("10") && percent(10).contains("%"), "the percent as the locale writes one")
        #expect(CoachOffer.savingText(percent: 10) == percent(10), "the one wording of a pack's percent")
    }

    /// A pack at the sessions' own price saves nothing and says no saving; an offer without packs says nothing.
    @Test func aPackThatSavesNothingSaysOnlyWhatItIs() {
        let lesson = CoachOffer.fixture(name: "Lesson", euros: 40, packs: [.fixture(sessions: 5, euros: 200)])
        let summary = CoachOfferPackSummary(offer: lesson, pack: .fixture(sessions: 5, euros: 200))

        #expect(summary.saving == nil && summary.line == summary.terms && summary.line == "5 sessions for \(euros(200))")
        #expect(CoachOfferPackSummary.summaries(of: .fixture(name: "Trial", euros: nil)).isEmpty)
        #expect(CoachOfferPackSummary.summaries(of: .fixture(name: "Lesson", euros: 40)).isEmpty)
    }

    /// Under a row whose pack keeps every rule stands what it comes to, as it is typed.
    @Test func theEditorSaysUnderARowWhatThePackComesTo() throws {
        let draft = makeDraft(packs: [row(5, "180"), row(10, "400", id: 1)])

        let cheaper = try #require(CoachOfferPackSummary(draft: draft, pack: draft.packs[0]))
        #expect(draft.packNote(under: draft.packs[0]) == .summary(cheaper))
        #expect(cheaper.saving == 10 && cheaper.line == "5 sessions for \(euros(180)) · save \(percent(10))")
        let even = try #require(CoachOfferPackSummary(draft: draft, pack: draft.packs[1]))
        #expect(draft.packNote(under: draft.packs[1]) == .summary(even) && even.saving == nil)
        #expect(even.line == "10 sessions for \(euros(400))", "at the sessions' price there is no saving to say")
        #expect(draft.packListIssue == nil && draft.offer != nil)

        var zloty = draft
        zloty.currencyCode = "PLN"
        #expect(CoachOfferPackSummary(draft: zloty, pack: zloty.packs[0])?.price.currencyCode == "PLN", "in the offer's currency")
    }

    /// Each rule a row breaks is said under that row, the first one where it breaks two, in place of what the
    /// pack comes to; the row beside it keeps its own line.
    @Test func eachRuleARowBreaksStandsUnderThatRow() {
        let broken: [(issue: OfferPackDraft.Issue, pack: OfferPackDraft)] = [
            (.sessionsOutOfRange, row(1, "30", id: 1)),
            (.sessionsOutOfRange, row(21, "700", id: 1)),
            (.sessionsRepeated, row(5, "170", id: 1)),
            (.priceMissing, row(10, "", id: 1)),
            (.priceMissing, row(10, "0", id: 1)),
            (.priceUnreadable, row(10, "€340", id: 1)),
            (.priceOutOfRange, row(10, "340.555", id: 1)),
            (.priceAboveSessions, row(10, "400.01", id: 1)),
        ]
        for (issue, pack) in broken {
            let draft = makeDraft(packs: [row(5, "180"), pack])
            #expect(draft.packNote(under: pack) == .issue(issue), "\(issue)")
            #expect(draft.packNote(under: draft.packs[0]) != .issue(issue), "the row beside it keeps its own line: \(issue)")
            #expect(draft.packListIssue == nil && draft.offer == nil, "an offer with such a pack cannot be saved: \(issue)")
        }
        let twice = makeDraft(packs: [row(5, "180"), row(5, "abc", id: 1)])
        #expect(twice.packNote(under: twice.packs[1]) == .issue(.sessionsRepeated), "the sessions before the price")
        #expect(CoachOfferPackSummary(draft: twice, pack: twice.packs[1]) == nil, "no price, nothing to sum up")
    }

    /// What is wrong with the list itself stands under the list, not under a row.
    @Test func theListsOwnRulesStandUnderTheList() {
        let four = makeDraft(packs: (0..<4).map { row($0 + 2, "60", id: $0) })
        #expect(four.packListIssue == .tooManyPacks && four.offer == nil && !four.packsAreFull)
        let fourNotes = four.packs.map { four.packNote(under: $0) }
        #expect(!fourNotes.contains(.issue(.tooManyPacks)), "each row still says what it comes to")

        let three = makeDraft(packs: (0..<3).map { row($0 + 2, "60", id: $0) })
        #expect(three.packListIssue == nil && three.packsAreFull && !three.canAddPack && three.offer != nil)
        #expect(!makeDraft(packs: [row(5, "180")]).packsAreFull)
    }

    /// Only an offer with a price has packs: a free one is offered none and shows no packs at all; rows left on
    /// an offer whose price was taken away stay on screen to be removed, and the list says why it cannot be saved.
    @Test func aFreeOfferIsOfferedNoPacksAndKeepsTheOnesItHadToBeRemoved() {
        var free = makeDraft(price: "")
        #expect(!free.showsPacks && !free.canAddPack && !free.packsAreFull && free.packListIssue == nil)
        free.addPack()
        #expect(free.packs.isEmpty && free.offer != nil, "nothing is added, and the free offer saves as before")

        var emptied = makeDraft(packs: [row(5, "180")])
        emptied.priceText = ""
        #expect(emptied.showsPacks && emptied.packListIssue == .offerIsFree && emptied.offer == nil && !emptied.canAddPack)
        emptied.removePack(id: 0)
        #expect(!emptied.showsPacks && emptied.packListIssue == nil && emptied.offer?.packs == nil)
        #expect(makeDraft().showsPacks && makeDraft().canAddPack, "an offer with a price is offered its first pack")
    }

    /// A row is added with a size no other row has and without a price, which its line asks for; removed, it
    /// leaves the others as they were.
    @Test func rowsAreAddedAndRemoved() throws {
        var draft = makeDraft(packs: [row(5, "180")])

        draft.addPack()
        let added = try #require(draft.packs.last)
        #expect(draft.packs.map(\.sessions) == [5, 10] && added.id == 1 && added.priceText.isEmpty)
        #expect(draft.packNote(under: added) == .issue(.priceMissing) && draft.offer == nil)
        draft.packs[1].priceText = "340"
        #expect(draft.offer?.packs == [.fixture(sessions: 5, euros: 180), .fixture(sessions: 10, euros: 340)])

        draft.removePack(id: 0)
        #expect(draft.packs.map(\.id) == [1] && draft.offer?.packs == [.fixture(sessions: 10, euros: 340)])
        draft.removePack(id: 1)
        #expect(draft.packs.isEmpty && draft.offer?.packs == nil && draft.showsPacks)
    }

    /// Every rule has words of its own, and the ones with a limit name it from the configuration.
    @Test func everyRuleIsWorded() {
        let messages = OfferPackDraft.Issue.allCases.map(Copy.message(for:))
        let range = AppConfig.Coaches.packSessionsRange

        #expect(Set(messages).count == OfferPackDraft.Issue.allCases.count && !messages.contains(""))
        let outOfRange = Copy.message(for: .sessionsOutOfRange)
        #expect(outOfRange.contains("\(range.lowerBound)") && outOfRange.contains("\(range.upperBound)"), "both limits are named")
        #expect(Copy.message(for: .tooManyPacks) == Copy.limit)
        #expect(Copy.message(for: .priceUnreadable) == AppBranding.Events.Create.priceUnreadable)
        #expect(Copy.message(for: .priceOutOfRange) == AppBranding.Events.Create.priceOutOfRange)
    }
}
