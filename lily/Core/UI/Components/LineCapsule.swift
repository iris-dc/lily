import SwiftUI

/// The outline of something that holds words and may hold more than a line of them (a status mark, a card's
/// control): a capsule round one line, and round more a rectangle whose corners keep one line's rounding, since
/// a capsule's ends would cut into the words' corners.
nonisolated struct LineCapsule: InsettableShape {
    /// Half the height of the shape while its words are one line.
    let lineRadius: CGFloat
    var inset: CGFloat = 0

    /// Whether a shape `height` high holds one line: up to a hair over twice the rounding, which a text's
    /// measured line may run past the size it was grown from.
    static func holdsOneLine(height: CGFloat, lineRadius: CGFloat) -> Bool {
        height <= 2 * lineRadius + DesignTokens.Layout.lineCapsuleSlack
    }

    /// The corners' rounding of a shape `height` high: half of it round one line, one line's round more.
    static func cornerRadius(height: CGFloat, lineRadius: CGFloat) -> CGFloat {
        holdsOneLine(height: height, lineRadius: lineRadius) ? height / 2 : lineRadius
    }

    func path(in rect: CGRect) -> Path {
        let oneLine = Self.holdsOneLine(height: rect.height, lineRadius: lineRadius)
        let radius = Self.cornerRadius(height: rect.height, lineRadius: lineRadius)
        let drawn = rect.insetBy(dx: inset, dy: inset)
        return Path(roundedRect: drawn, cornerRadius: max(0, radius - inset), style: oneLine ? .circular : .continuous)
    }

    func inset(by amount: CGFloat) -> LineCapsule {
        LineCapsule(lineRadius: lineRadius, inset: inset + amount)
    }
}
