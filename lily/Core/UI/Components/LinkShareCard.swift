import SwiftUI

/// A link to hand out: the link in full on a card, a line about it where the sheet has one, and under them Share
/// as the call to action with Copy as its quiet sibling. Share asks the app's presenter for the system's sheet
/// (`ShareButton`); Copy says "Copied" in place for a moment, so the copy needs no popup. What is shared, the
/// copy itself and its moment are the sheet's model's; the texts and the identifiers are the sheet's. A word too
/// long for its capsule beside the glyph stands alone, and one the capsule cannot hold at all gives way to the
/// glyph (`DetailBarPrimaryLabel`): no label breaks inside a word.
struct LinkShareCard: View {
    /// The link, with the name the log gives it when it is shared.
    let request: ShareRequest
    /// What the link does, under the card; none on a sheet that says it elsewhere.
    var note: String?
    let labels: LinkShareLabels
    let identifiers: LinkShareIdentifiers
    /// True while Copy reads "Copied".
    let isCopied: Bool
    let onCopy: () async -> Void

    private var link: URL { request.link }

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
            GlassCard {
                // Wraps rather than truncates, and breaks anywhere rather than hyphenating: a link cut in the
                // middle, or shown with a hyphen it does not hold, is no link. Copy and Share carry the link
                // itself, so the shown text is not selectable.
                Text(link.absoluteString.breakingAnywhere)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(link.absoluteString)
                    .accessibilityIdentifier(identifiers.link)
            }
            if let note {
                Text(note)
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, DesignTokens.Spacing.xs)
            }
            actions
                .padding(.top, DesignTokens.Spacing.sm)
        }
    }

    private var actions: some View {
        GlassEffectContainer(spacing: DesignTokens.Spacing.md) {
            VStack(spacing: DesignTokens.Spacing.md) {
                ShareButton(request: request) {
                    DetailBarPrimaryLabel(title: labels.share, systemImage: DesignTokens.Symbols.share)
                }
                .lilyProminentButton()
                .accessibilityLabel(labels.share)
                .accessibilityIdentifier(identifiers.share)
                AsyncButton(action: onCopy) {
                    DetailBarPrimaryLabel(title: copyTitle,
                                          systemImage: isCopied ? DesignTokens.Symbols.copied : DesignTokens.Symbols.copy)
                }
                .lilyGlassButton(labelColor: .lilyInk)
                .accessibilityLabel(copyTitle)
                .accessibilityIdentifier(identifiers.copy)
            }
        }
    }

    private var copyTitle: String { isCopied ? labels.copied : labels.copy }
}

/// What Share reads, and Copy before and for a moment after a copy.
nonisolated struct LinkShareLabels: Sendable {
    let share: String
    let copy: String
    let copied: String
}

/// The identifiers of the link's text and of the two buttons.
nonisolated struct LinkShareIdentifiers: Sendable {
    let link: String
    let share: String
    let copy: String
}
