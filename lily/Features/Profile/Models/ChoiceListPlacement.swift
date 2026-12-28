import CoreGraphics

/// Where a settings card's list of choices opens and how many whole rows it shows. Upward, where the floating tab
/// bar is not, while every row it would show fits over the card; else to the side that holds more rows, with as
/// many as fit there, so the list never ends inside a row.
nonisolated struct ChoiceListPlacement: Equatable {
    let opensUpward: Bool
    let rows: Int

    /// `card` is where the card stands in the window and `footInset` what the window keeps of its foot. Before
    /// either is measured the list opens as it does where it has all the room: upward, `dropdownRows` at most.
    static func resolve(choices: Int,
                        rowHeight: CGFloat,
                        card: CGRect?,
                        windowHeight: CGFloat?,
                        footInset: CGFloat) -> ChoiceListPlacement {
        let wanted = min(choices, DesignTokens.Layout.dropdownRows)
        guard let card, let windowHeight, rowHeight > 0 else {
            return ChoiceListPlacement(opensUpward: true, rows: wanted)
        }
        let above = wholeRows(of: rowHeight, in: card.minY - DesignTokens.Layout.dropdownHeadReserve)
        let foot = footInset + DesignTokens.Layout.dropdownFootReserve
        let below = wholeRows(of: rowHeight, in: windowHeight - foot - card.maxY)
        if above >= wanted { return ChoiceListPlacement(opensUpward: true, rows: wanted) }
        if below >= above { return ChoiceListPlacement(opensUpward: false, rows: max(1, min(wanted, below))) }
        return ChoiceListPlacement(opensUpward: true, rows: max(1, above))
    }

    private static func wholeRows(of rowHeight: CGFloat, in room: CGFloat) -> Int {
        max(0, Int(room / rowHeight))
    }
}
