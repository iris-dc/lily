import SwiftUI

extension View {
    /// On the pane under a segmented picker: the leaving segment's content fades out while the chosen one fades in,
    /// both in place, whatever the two are built of. Nothing moves, so it runs under either motion preference.
    func segmentFade(on selection: some Hashable) -> some View {
        modifier(SegmentFade(selection: selection))
    }
}

private struct SegmentFade<Selection: Hashable>: ViewModifier {
    let selection: Selection

    func body(content: Content) -> some View {
        // The container that holds a view carries out its removal and insertion, so the pane brings its own and
        // animates that: an animation on the content alone would leave the swap to the caller's stack, unanimated.
        VStack(spacing: 0) {
            content
                .transition(.opacity)
                // An identity per segment makes the switch a swap even where both segments draw one view type.
                .id(selection)
        }
        .animation(.easeInOut(duration: DesignTokens.Duration.normal), value: selection)
    }
}
