import SwiftUI

extension Animation {
    /// The curve of content fading into the space it was awaited in: `arrivalFade(on:)`'s, and that of the few
    /// places that fade by hand.
    static var arrival: Animation { .easeInOut(duration: DesignTokens.Duration.arrival) }
}

extension View {
    /// On what a screen draws for a load: when `phase` moves (waiting, arrived, failed, empty), what stood there
    /// fades out and what takes its place fades in, both in place (`InPlaceFade`). `phase` names the state, never
    /// the content, so content that changes after it arrived keeps its identity.
    func arrivalFade(on phase: some Hashable) -> some View {
        modifier(InPlaceFade(key: phase, animation: .arrival))
    }
}
