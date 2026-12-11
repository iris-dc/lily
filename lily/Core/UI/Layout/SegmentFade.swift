import SwiftUI

extension View {
    /// On the pane under a segmented picker: the leaving segment's content fades out while the chosen one fades in,
    /// both in place, whatever the two are built of (`InPlaceFade`).
    func segmentFade(on selection: some Hashable) -> some View {
        modifier(InPlaceFade(key: selection, animation: .easeInOut(duration: DesignTokens.Duration.fast)))
    }
}
