import SwiftUI

nonisolated extension DesignTokens.Symbols {
    /// Over the title of a request that was sent.
    static let requestSent = "checkmark.circle.fill"
}

nonisolated extension DesignTokens.Layout {
    /// The mark over the title of a request that was sent.
    static let requestSentGlyph: CGFloat = 46
    /// How far the "Say hello" field grows before its text scrolls.
    static let helloFieldLines = 1...3
}

nonisolated extension DesignTokens.Opacity {
    /// A ready line of "Say hello" that takes no tap right now, while a message is on its way or the backend's
    /// pause runs: plainly off, still readable.
    static let helloLineOff: Double = 0.5
}
