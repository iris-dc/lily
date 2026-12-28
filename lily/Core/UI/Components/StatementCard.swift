import SwiftUI

/// One plain statement on a card: its mark in the accent beside a title and a line, read as one. In a list of
/// them the marks share one column, so the titles start on one line whatever a mark's width.
struct StatementCard: View {
    let symbol: String
    let title: String
    let message: String

    var body: some View {
        GlassCard {
            Label {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                    Text(title)
                        .font(LilyTheme.Fonts.itemTitle)
                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } icon: {
                Image(systemName: symbol)
                    .foregroundStyle(Color.lilyAccent)
            }
            .labelStyle(.iconColumn)
        }
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        StatementCard(symbol: DesignTokens.Symbols.premium, title: "A title", message: "One line that says what it is.")
            .padding()
    }
}
#endif
