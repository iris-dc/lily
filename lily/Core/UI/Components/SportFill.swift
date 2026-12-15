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

    /// The surface of a sport's mark that can be chosen (a type bubble, a map pin): the app's glass, and over it the
    /// sport fill while chosen, faded so a caller's animation carries it in and out. The glass is not the interactive
    /// one: that swells a pressed circle into its neighbours and redraws the fill's glow in steps while it settles.
    /// On a glass surface (`\.standsOnGlass`) the mark draws the same look itself, a dark well with a light rim.
    func sportSelection<S: InsettableShape>(isSelected: Bool, in shape: S) -> some View {
        modifier(SportSelection(isSelected: isSelected, shape: shape))
    }
}

private struct SportSelection<S: InsettableShape>: ViewModifier {
    let isSelected: Bool
    let shape: S
    @Environment(\.standsOnGlass) private var standsOnGlass

    func body(content: Content) -> some View {
        let marked = content.background { SportFill(shape: shape).opacity(isSelected ? 1 : 0) }
        if standsOnGlass {
            marked.background { well }
        } else {
            marked.lilyGlass(in: shape)
        }
    }

    private var well: some View {
        shape
            .fill(.black.opacity(DesignTokens.Opacity.typeBubbleWell))
            .overlay {
                shape.strokeBorder(.white.opacity(DesignTokens.Opacity.typeBubbleRim),
                                   lineWidth: DesignTokens.Layout.typeBubbleRimWidth)
            }
    }
}
