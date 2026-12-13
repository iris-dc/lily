import SwiftUI

nonisolated extension DesignTokens.Symbols {
    /// A session's mark on the Coaching pane's line of today's hours. A glyph, so it sits on the text's baseline
    /// and grows with the type.
    static let todayMark = "circle.fill"
}

nonisolated extension DesignTokens.Layout {
    /// The column the marks of today's sessions share at the default type size, and the rule down its middle.
    static let todayMarkColumn: CGFloat = 12
    static let todayRuleWidth: CGFloat = 2
}

nonisolated extension DesignTokens.Opacity {
    /// A session of today that is over: plainly quieter than the ones still to come, still readable.
    static let endedSession: Double = 0.5
    /// The rule behind the marks of today's sessions: a line, not a border.
    static let todayRule: Double = 0.14
}
