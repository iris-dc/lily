import SwiftUI

/// A notice about a pack of sessions, in the family of the booking notices: the coaches' glyph for the mark, what
/// happened as the caption ("Pack requested", "Pack confirmed", "Pack declined", "Pack closed", "Request
/// withdrawn"), who and which offer in one line with the person and the offer in bold, and the pack's terms
/// beside the pack's mark. A notice that names no person or no offer keeps the caption and the terms. A tap lands
/// on the pane the pack stands on for the reader, the Coaching pane for the pack's coach and My sessions for the
/// person who asked; the chevron says so in words for VoiceOver, as the opener would land the tap now.
struct PackNoticeCard: View {
    let item: InboxItem
    let pack: PackNoticePayload
    let viewModel: InboxViewModel

    var body: some View {
        InboxOpenCard(item: item,
                      isBusy: viewModel.isBusy(item),
                      symbol: DesignTokens.Symbols.coaches,
                      openLabel: viewModel.openLabel(for: pack)) {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                if let title = PackNoticePayload.title(for: item.kind) {
                    Text(title)
                        .font(LilyTheme.Fonts.caption)
                        .foregroundStyle(.secondary)
                }
                if let person = pack.personName(for: item.kind).nonBlankTrimmed, let offer = pack.offerName.nonBlankTrimmed {
                    sentence(person: person, offer: offer)
                        .font(.body)
                }
                if let terms = pack.termsLine {
                    Label(terms, systemImage: DesignTokens.Symbols.playerPack)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        } action: {
            Task { await viewModel.openPack(for: item) }
        }
    }

    /// "**Piotr** asks for the **Lesson** pack": the person and the offer in bold inside the localized copy,
    /// wherever a language puts them, as a conversation's card sets them (`BookingCardSentence`).
    private func sentence(person: String, offer: String) -> Text {
        BookingCardSentence.text(person: person, offer: offer) { person, offer in
            pack.sentence(for: item.kind, person: person, offer: offer) ?? offer
        }
    }
}
