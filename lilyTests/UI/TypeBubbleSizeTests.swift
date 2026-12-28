import CoreGraphics
import Testing
@testable import lily

/// The two sizes a type picker draws its bubbles at, judged by the honeycomb they give: a screen that is all bubbles
/// and the narrower column of a form's row or a panel.
struct TypeBubbleSizeTests {
    private func columns(across width: CGFloat, aimingAt diameter: CGFloat) -> Int {
        HoneycombArrangement.metrics(width: width,
                                     targetDiameter: diameter,
                                     gap: DesignTokens.Spacing.sm,
                                     columns: .init(fewest: DesignTokens.Layout.typeBubbleMinimumColumns)).columns
    }

    /// The interests page's honeycomb, which the wizard's type step now shares: four across a phone.
    @Test func aPageOfBubblesIsFourAcrossAPhone() {
        #expect(DesignTokens.Layout.typeBubbleDiameter == 80)
        #expect(columns(across: 370, aimingAt: DesignTokens.Layout.typeBubbleDiameter) == 4)
    }

    /// A form's row is narrower than the screen by its margins and insets (295 pt on the narrowest phone, 338 pt on
    /// an iPhone 17 Pro): the folded head of a filter, "any" and the first types, must still stand in one line.
    @Test(arguments: [295, 311, 322, 338] as [CGFloat])
    func aFormsRowHoldsTheFoldedHeadInOneLine(width: CGFloat) {
        let head = 1 + DesignTokens.Layout.collapsedTypeChipCount
        #expect(columns(across: width, aimingAt: DesignTokens.Layout.typeBubbleFormDiameter) >= head)
    }

    /// Why a form has a size of its own: at the page's aim the narrowest row would hold three.
    @Test func thePagesAimIsTooWideForAFormsRow() {
        #expect(columns(across: 295, aimingAt: DesignTokens.Layout.typeBubbleDiameter) == 3)
    }

    /// Discover's dropdown is narrower still: its width less its margins.
    @Test func discoversPanelIsFourAcross() {
        let width = DesignTokens.Layout.filterPanelWidth - 2 * DesignTokens.Spacing.lg
        #expect(columns(across: width, aimingAt: DesignTokens.Layout.typeBubbleFormDiameter) == 4)
    }

    /// Display Zoom leaves a form's row about 250 pt: three larger bubbles, never four that no name fits.
    @Test func aNarrowRowFallsBackToThreeLargerBubbles() {
        let metrics = HoneycombArrangement.metrics(width: 250,
                                                   targetDiameter: DesignTokens.Layout.typeBubbleFormDiameter,
                                                   gap: DesignTokens.Spacing.sm,
                                                   columns: .init(fewest: DesignTokens.Layout.typeBubbleMinimumColumns))
        #expect(metrics.columns == 3)
        #expect(metrics.diameter > DesignTokens.Layout.typeBubbleFormDiameter)
    }

    /// A page of fields is wider than a card's row and would hold a fifth bubble at the form's aim, smaller than
    /// in any card: on a phone a form stands four across there too, at the size a page's bubbles have.
    @Test func aFormOnAPageOfFieldsIsFourAcrossAPhone() {
        #expect(TypePickerSize.form.maximumColumns(in: .compact) == 4)
        let page = HoneycombArrangement.metrics(width: 370,
                                                targetDiameter: DesignTokens.Layout.typeBubbleFormDiameter,
                                                gap: DesignTokens.Spacing.sm,
                                                columns: .init(fewest: DesignTokens.Layout.typeBubbleMinimumColumns,
                                                               most: TypePickerSize.form.maximumColumns(in: .compact)))
        #expect(page == HoneycombArrangement.Metrics(columns: 4, diameter: 86.5))
    }

    /// A regular width holds what fits, and a page of bubbles was never held back.
    @Test func onlyAFormOnAPhoneIsHeldToFour() {
        #expect(TypePickerSize.form.maximumColumns(in: .regular) == nil)
        #expect(TypePickerSize.form.maximumColumns(in: .wide) == nil)
        #expect(TypePickerSize.page.maximumColumns(in: .compact) == nil)
    }

    /// A form's list may unfold, so its short row stands at the leading edge, where no bubble moves when the rest
    /// follows; a page's list is drawn whole and centres its last row.
    @Test func aFormKeepsItsShortRowLeadingAndAPageCentresIt() {
        #expect(TypePickerSize.form.shortRow == .leading)
        #expect(TypePickerSize.page.shortRow == .centred)
    }

    /// What the leading row buys a form: a head that does not fill its line (five bubbles under four columns, six
    /// under the three of Display Zoom) stands where it will once the list unfolds. Centred, it would not.
    @Test(arguments: [(4, 5), (3, 6)])
    func aFormsFoldedHeadStandsWhereTheWholeListPutsIt(columns: Int, head: Int) {
        let metrics = HoneycombArrangement.Metrics(columns: columns, diameter: DesignTokens.Layout.typeBubbleFormDiameter)
        let gap = DesignTokens.Spacing.sm
        let whole = 1 + EventType.known.count
        func origins(_ count: Int, _ size: TypePickerSize) -> [CGPoint] {
            HoneycombArrangement.origins(count: count, metrics: metrics, gap: gap, shortRow: size.shortRow)
        }
        #expect(origins(head, .form) == Array(origins(whole, .form).prefix(head)))
        #expect(origins(head, .page) != Array(origins(whole, .page).prefix(head)))
    }
}
