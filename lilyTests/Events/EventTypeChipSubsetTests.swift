import Foundation
import Testing
@testable import lily

/// The folded type picker's rule, shared by every form that folds its types: the head of the list plus the selection
/// while collapsed, the whole list once expanded, and a search that reaches every type whatever the expansion — one
/// pure function (`EventTypeChipSubset.visible`) over the shared `String.matchesSearch`, tested as one. Every picker
/// hands it the set its `TypeSelection` holds and the types it offers.
struct EventTypeChipSubsetTests {
    /// The top three is the product decision, so the number is pinned, not just read back from the constant.
    private let topOfTheList = Array(EventType.known.prefix(3))

    @Test func collapsedShowsTheHeadOfTheListAndTheExpander() {
        #expect(DesignTokens.Layout.collapsedTypeChipCount == 3)
        let visible = EventTypeChipSubset.visible(matching: "", expanded: false, selected: [.football])
        #expect(visible.types == [.football, .basketball, .tennis])
        #expect(visible.types == topOfTheList)
        #expect(visible.showsExpander)
        #expect(!visible.showsCollapser && visible.rest.isEmpty)
    }

    @Test func aSelectionBeyondTheHeadIsAppendedSoTheChoiceIsNeverHidden() {
        let visible = EventTypeChipSubset.visible(matching: "", expanded: false, selected: [.yoga])
        #expect(visible.types == topOfTheList + [.yoga])
        #expect(visible.showsExpander)
    }

    /// A type from a newer backend draws as Other yet is never offered in a chip or picker; the compact picker
    /// keeps that rule rather than appending a selected unknown.
    @Test func anUnknownSelectionIsNeverOffered() {
        let visible = EventTypeChipSubset.visible(matching: "", expanded: false, selected: [.unknown("cricket")])
        #expect(visible.types == topOfTheList)
        #expect(visible.showsExpander)
    }

    /// Unfolding never reorders the head: the rest is appended after it in the same flow, every known type exactly
    /// once across the two lists, Show less trailing, so no chip relocates when the fold swaps.
    @Test func expandedKeepsTheHeadAndAppendsTheRest() {
        let collapsed = EventTypeChipSubset.visible(matching: "", expanded: false, selected: [.yoga])
        let visible = EventTypeChipSubset.visible(matching: "", expanded: true, selected: [.yoga])
        #expect(visible.types == collapsed.types && visible.types == topOfTheList + [.yoga])
        #expect(visible.rest == EventType.known.filter { !visible.types.contains($0) }, "the rest keeps the known order")
        #expect((visible.types + visible.rest).sorted { $0.wireName < $1.wireName }
                    == EventType.known.sorted { $0.wireName < $1.wireName })
        #expect(!visible.showsExpander)
        #expect(visible.showsCollapser, "Show less trails the rest, so the wall folds back")
    }

    @Test func aSearchReachesEveryTypeRegardlessOfExpansion() {
        let collapsed = EventTypeChipSubset.visible(matching: "yoga", expanded: false, selected: [])
        #expect(collapsed.types == [.yoga])
        #expect(!collapsed.matchesNothing)
        #expect(!collapsed.showsExpander && !collapsed.showsCollapser, "a search needs neither control")
        #expect(collapsed == EventTypeChipSubset.visible(matching: "yoga", expanded: true, selected: []))
    }

    /// A choice is never hidden, by a search either: what is chosen and no match follows the matches, in the
    /// list's order, and a chosen match stands once, where it matched.
    @Test func aSearchKeepsWhatIsChosenInSightAfterTheMatches() {
        let single = EventTypeChipSubset.visible(matching: "ho", expanded: false, selected: [.football])
        #expect(single.types == [.hockey, .football])
        let several = EventTypeChipSubset.visible(matching: "ho", expanded: true, selected: [.yoga, .hockey, .football])
        #expect(several.types == [.hockey, .football, .yoga])
        #expect(several.rest.isEmpty && !several.matchesNothing)
        let unknown = EventTypeChipSubset.visible(matching: "ho", expanded: false, selected: [.unknown("cricket")])
        #expect(unknown.types == [.hockey], "a choice that is not offered is not drawn")
    }

    @Test func aSearchNoNameContainsShowsTheChoiceAloneAndSaysSo() {
        let nothing = EventTypeChipSubset.visible(matching: "zzz", expanded: false, selected: [])
        #expect(nothing.types.isEmpty && nothing.matchesNothing)
        #expect(!nothing.showsExpander)
        let chosen = EventTypeChipSubset.visible(matching: "zzz", expanded: false, selected: [.football])
        #expect(chosen.types == [.football])
        #expect(chosen.matchesNothing, "the picker says nothing matches over the choice it keeps")
    }

    /// An unfolded list keeps the head it unfolded on until a fold, but a search reads the choice as it stands:
    /// what was picked in the rest since stays after the matches, and what was dropped for it does not.
    @Test func aSearchInAnUnfoldedListReadsTheChoiceAsItStands() {
        let pinned: Set<EventType> = [.padel]
        let chosen: Set<EventType> = [.yoga]
        #expect(EventTypeChipSubset.selected(matching: " ", chosen: chosen, pinned: pinned) == pinned,
                "with no query a pick in the rest moves no bubble")
        let searching = EventTypeChipSubset.selected(matching: "ten", chosen: chosen, pinned: pinned)
        #expect(searching == chosen)
        let visible = EventTypeChipSubset.visible(matching: "ten", expanded: true, selected: searching)
        #expect(visible.types == [.tennis, .tableTennis, .yoga], "the choice follows the matches; the old one is gone")
        #expect(EventTypeChipSubset.selected(matching: "", chosen: chosen, pinned: nil) == chosen, "folded, nothing is pinned")
    }

    /// A page of choices (a wizard's type step) is drawn whole, in the offer's order, and searched by the folded
    /// list's rule: the matches, then what is chosen, and the choice alone where nothing matches.
    @Test func aListDrawnWholeIsSearchedByTheSameRule() {
        let atRest = EventTypeChipSubset.whole(matching: " ", selected: [.yoga])
        #expect(atRest.types == EventType.known && atRest.rest.isEmpty)
        #expect(!atRest.showsExpander && !atRest.showsCollapser && atRest.offersAny)

        let searching = EventTypeChipSubset.whole(matching: "ho", selected: [.football])
        #expect(searching.types == [.hockey, .football])
        #expect(searching == EventTypeChipSubset.visible(matching: "ho", expanded: false, selected: [.football]))

        let nothing = EventTypeChipSubset.whole(matching: "zzz", selected: [.football])
        #expect(nothing.types == [.football])
        #expect(nothing.matchesNothing && !nothing.offersAny)

        let narrower = EventTypeChipSubset.whole(matching: "", selected: [], among: AppConfig.Interests.offered)
        #expect(narrower.types == AppConfig.Interests.offered)
    }

    /// The "any" entry leads the list while anything answers the query, its own title included, so a search for
    /// "any" finds it; where nothing answers, the picker's line stands in its place.
    @Test func theAnyEntryStandsWhileAnythingAnswersTheQuery() {
        let byAType = EventTypeChipSubset.visible(matching: "ho", expanded: false, selected: [], anyTitle: "Any type")
        #expect(byAType.offersAny && byAType.types == [.hockey])

        let byItsTitle = EventTypeChipSubset.whole(matching: "any", selected: [.football], anyTitle: "Any type")
        #expect(byItsTitle.types == [.football], "no type answers, so the choice stands alone beside the entry")
        #expect(byItsTitle.offersAny && !byItsTitle.matchesNothing)

        let untitled = EventTypeChipSubset.whole(matching: "any", selected: [.football])
        #expect(untitled.matchesNothing && !untitled.offersAny, "a picker with no such entry has nothing to find")

        let nothing = EventTypeChipSubset.visible(matching: "zzz", expanded: true, selected: [], anyTitle: "Any type")
        #expect(nothing.matchesNothing && !nothing.offersAny)
    }

    /// The filter's multi-select: every chosen known type joins the head, in the known list's order, not the pick's.
    @Test func aSelectedSetJoinsTheHeadInTheKnownOrder() {
        let visible = EventTypeChipSubset.visible(matching: "",
                                                  expanded: false,
                                                  selected: Set([EventType.yoga, .padel, .football]))
        #expect(visible.types == topOfTheList + [.padel, .yoga])
        #expect(visible.showsExpander)

        let unknownOnly = EventTypeChipSubset.visible(matching: "",
                                                      expanded: false,
                                                      selected: Set([EventType.unknown("cricket")]))
        #expect(unknownOnly.types == topOfTheList, "an unknown selection is never offered")

        let searching = EventTypeChipSubset.visible(matching: "yoga",
                                                    expanded: false,
                                                    selected: Set([EventType.football]))
        #expect(searching.types == [.yoga, .football] && !searching.showsExpander, "a query keeps the selection")
    }

    @Test func theMatchIsCaseAndDiacriticInsensitiveAndABlankQueryCollapses() {
        #expect("Fútbol".matchesSearch("futbol"))
        #expect("Table tennis".matchesSearch(" TENNIS "))
        #expect(!"Tennis".matchesSearch("yoga"))
        let blank = EventTypeChipSubset.visible(matching: "   ", expanded: false, selected: [.football])
        #expect(blank.types == topOfTheList)
        #expect(blank.showsExpander)
    }

    /// A picker that offers fewer types (a coach's sports leave Other out) folds that list: the head is cut from
    /// it, a chosen type of it joins the head, and neither the rest nor a search reaches what it leaves out.
    @Test func aNarrowerOfferFoldsItsOwnList() {
        let offered = AppConfig.Interests.offered
        #expect(!offered.contains(.other))

        let folded = EventTypeChipSubset.visible(matching: "", expanded: false, selected: [.yoga, .other], among: offered)
        #expect(folded.types == Array(offered.prefix(3)) + [.yoga], "a choice that is not offered is not drawn")

        let whole = EventTypeChipSubset.visible(matching: "", expanded: true, selected: [.yoga], among: offered)
        #expect(whole.types == folded.types)
        #expect(whole.types + whole.rest == folded.types + offered.filter { !folded.types.contains($0) })
        #expect(!whole.rest.contains(.other))

        let searching = EventTypeChipSubset.visible(matching: EventType.other.displayName,
                                                    expanded: false,
                                                    selected: [],
                                                    among: offered)
        #expect(!searching.types.contains(.other))
    }
}
