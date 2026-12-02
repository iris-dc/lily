import SwiftUI

extension LilyTheme {
    /// The sport marks' fill: maroon low, the accent high, so the mark carries the app's red without competing with a
    /// prominent button's flat accent.
    static var sportGradient: LinearGradient {
        LinearGradient(colors: [.lilyAccentDeep, .lilyAccent], startPoint: .bottomLeading, endPoint: .topTrailing)
    }
}

/// The sport fill in `shape`, with a hairline rim and a soft accent glow that lift it off the glass it sits on. A
/// plain fill, not glass: it is a mark. A view of its own for a surface that fades it in.
struct SportFill<S: InsettableShape>: View {
    let shape: S

    var body: some View {
        shape
            .fill(LilyTheme.sportGradient)
            .overlay {
                shape.strokeBorder(.white.opacity(DesignTokens.Opacity.sportMarkRim),
                                   lineWidth: DesignTokens.Layout.sportMarkRimWidth)
            }
            .shadow(color: .lilyAccent.opacity(DesignTokens.Opacity.sportMarkGlow),
                    radius: DesignTokens.Layout.sportMarkGlowRadius)
    }
}

extension View {
    /// Draws the sport fill behind the view in `shape`.
    func sportFill<S: InsettableShape>(in shape: S) -> some View {
        background { SportFill(shape: shape) }
    }
}
