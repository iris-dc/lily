import SwiftUI
import UIKit

/// The place of a share control on screen, kept for the system's sheet to point at: an empty view UIKit can
/// find, which takes no touch and says nothing to VoiceOver.
private struct ShareAnchorMark: UIViewRepresentable {
    let anchor: ShareAnchor

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        anchor.view = view
    }
}

extension View {
    /// Marks this view as where `anchor`'s share is asked for.
    func shareAnchor(_ anchor: ShareAnchor) -> some View {
        background {
            ShareAnchorMark(anchor: anchor)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    /// For a share asked for in the top bar, whose item is no view of the screen's: marks the place under the
    /// bar's trailing item, at the screen's top trailing corner. The bar's item itself stays the system's plain
    /// button, with nothing of the app's laid into it.
    func barShareAnchor(_ anchor: ShareAnchor) -> some View {
        overlay(alignment: .topTrailing) {
            Color.clear
                .frame(width: DesignTokens.Sharing.barAnchorSize.width, height: DesignTokens.Sharing.barAnchorSize.height)
                .shareAnchor(anchor)
                .padding(.trailing, DesignTokens.Sharing.barAnchorInset)
                .allowsHitTesting(false)
        }
    }
}
