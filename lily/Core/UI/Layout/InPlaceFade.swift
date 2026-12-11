import SwiftUI

/// Swaps what a view draws in place whenever `key` changes: the leaving content fades out while the next fades
/// in, whatever the two are built of. Nothing moves, so it runs under either motion preference. Behind
/// `segmentFade(on:)` and `arrivalFade(on:)`, which name the two occasions and their pace.
struct InPlaceFade<Key: Hashable>: ViewModifier {
    let key: Key
    let animation: Animation

    func body(content: Content) -> some View {
        // The container that holds a view carries out its removal and insertion, so the modifier brings its own
        // and animates that: an animation on the content alone would leave the swap to the caller's stack,
        // unanimated.
        VStack(spacing: 0) {
            content
                .transition(.opacity)
                // An identity per key makes the change a swap even where both sides draw one view type.
                .id(key)
        }
        .animation(animation, value: key)
    }
}
