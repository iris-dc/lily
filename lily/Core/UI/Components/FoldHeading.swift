import SwiftUI

/// The heading of a section that folds down to it: the section's name, how many rows it holds and a chevron that
/// points the way a tap goes ("Past · 6"). The whole line is the button, which tells assistive technology whether
/// the section is open. The rows land or leave in one frame with the chevron, as they do under `ShowMoreControls`.
/// It takes the room of its words alone, as a section's title does (`SectionTitle`), so it stands as far from
/// its neighbours as one; the button is laid over that room and keeps a finger's height, reaching past the line
/// over and under it.
struct FoldHeading: View {
    let title: String
    /// How many rows the section holds, shown or not.
    let count: Int
    let isOpen: Bool
    let identifier: String
    let onToggle: () -> Void

    var body: some View {
        line
            .font(LilyTheme.Fonts.sectionTitle)
            .hidden()
            .accessibilityHidden(true)
            .overlay {
                Button {
                    withoutAnimation(onToggle)
                } label: {
                    line
                }
                .lilyTextButton(font: LilyTheme.Fonts.sectionTitle)
                .accessibilityValue(isOpen ? AppBranding.Fold.expanded : AppBranding.Fold.collapsed)
                .accessibilityIdentifier(identifier)
            }
            .padding(.horizontal, DesignTokens.Layout.screenMargin)
            // One piece of geometry: moved by a list that settles, its words and its chevron travel as one,
            // not each on the clock of its own place in the button.
            .geometryGroup()
    }

    /// The heading's words and its chevron: once as the room the heading takes, once as the button's label.
    private var line: some View {
        HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Spacing.sm) {
            Text("\(title)\(Text(countSuffix).foregroundStyle(.secondary))")
                .multilineTextAlignment(.leading)
            Spacer(minLength: DesignTokens.Spacing.sm)
            Image(systemName: isOpen ? DesignTokens.Symbols.chevronUp : DesignTokens.Symbols.chevronDown)
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
    }

    /// " · 6", in the app's language.
    private var countSuffix: String {
        AppBranding.Events.captionSeparator + count.formatted(.number.locale(AppLocale.locale))
    }
}

#Preview {
    ContentScreen {
        VStack(alignment: .leading) {
            FoldHeading(title: "Called off", count: 2, isOpen: false, identifier: "called-off", onToggle: {})
            FoldHeading(title: "Past", count: 6, isOpen: true, identifier: "past", onToggle: {})
        }
    }
}
