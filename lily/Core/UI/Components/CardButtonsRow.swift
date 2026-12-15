import SwiftUI

/// The buttons of a card that share a line (`lilyCardButton(_:)`): side by side while they fit there, under each
/// other otherwise (a longer language, a large type size). Either way a gap of its own keeps two apart, the same
/// at every type size: the buttons are laid out as they are drawn and bring no room with them.
struct CardButtonsRow<Buttons: View>: View {
    @ViewBuilder let buttons: () -> Buttons

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: DesignTokens.Layout.cardControlGap) { buttons() }
            VStack(alignment: .leading, spacing: DesignTokens.Layout.cardControlStackGap) { buttons() }
        }
    }
}
