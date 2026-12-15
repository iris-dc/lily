import Testing
@testable import lily

/// What each kind of type choice draws chosen (`TypeSelection`): the rule every type picker shares, whether it holds
/// exactly one type, one or none, or any number.
struct TypeSelectionTests {
    @Test func aSingleChoiceDrawsItsOneTypeAndNeverTheAnyEntry() {
        let selection = TypeSelection.one(.padel)
        #expect(selection.isSelected(.padel))
        #expect(!selection.isSelected(.tennis))
        #expect(!selection.isSelected(nil))
        #expect(selection.types == [.padel])
    }

    @Test func aChoiceLeftOpenDrawsTheAnyEntryAndNoType() {
        let open = TypeSelection.oneOrAny(nil)
        #expect(open.isSelected(nil))
        let chosen = EventType.known.filter { open.isSelected($0) }
        #expect(chosen.isEmpty)
        #expect(open.types.isEmpty)
    }

    @Test func aChoiceMadeWhereAnyIsOfferedDrawsThatTypeAlone() {
        let made = TypeSelection.oneOrAny(.yoga)
        #expect(!made.isSelected(nil))
        let chosen = EventType.known.filter { made.isSelected($0) }
        #expect(chosen == [.yoga])
        #expect(made.types == [.yoga])
    }

    @Test func aMultipleChoiceDrawsTheAnyEntryOnlyWhileNothingIsChosen() {
        let none = TypeSelection.many([])
        #expect(none.isSelected(nil))
        #expect(!none.isSelected(.football))

        let two = TypeSelection.many([.football, .tennis])
        #expect(!two.isSelected(nil))
        let chosen = EventType.known.filter { two.isSelected($0) }
        #expect(chosen == [.football, .tennis])
        #expect(two.types == [.football, .tennis])
    }

    /// A type from a newer backend is held by name and never mistaken for Other, which it only draws as.
    @Test func aTypeThisBuildDoesNotKnowIsChosenByItsName() {
        let selection = TypeSelection.many([.unknown("cricket")])
        #expect(selection.isSelected(.unknown("cricket")))
        #expect(!selection.isSelected(.other))
        #expect(!selection.isSelected(nil))
    }

    /// The folded picker builds its head from the types its selection holds (`FoldedTypePicker`), whichever of the
    /// three it is, so every form that folds its types keeps the choice in sight.
    @Test(arguments: [TypeSelection.one(.yoga), .oneOrAny(.yoga), .many([.yoga])])
    func aFoldedListKeepsEveryVariantsChoiceInItsHead(selection: TypeSelection) {
        let visible = EventTypeChipSubset.visible(matching: "", expanded: false, selected: selection.types)
        #expect(visible.types == [.football, .basketball, .tennis, .yoga])
    }

    /// A choice left open folds to the head alone.
    @Test func aFoldedListOfAChoiceLeftOpenIsTheHeadAlone() {
        let visible = EventTypeChipSubset.visible(matching: "", expanded: false, selected: TypeSelection.oneOrAny(nil).types)
        #expect(visible.types == [.football, .basketball, .tennis])
    }
}
