import SwiftUI

/// What became of a pack of sessions, in the conversation of the two, on the booking cards' surface and in a
/// session card's lines: the caption says what happened ("Pack requested", "Pack confirmed", "Pack declined",
/// "Request withdrawn", "Pack closed"), under it stands the offer's name as a session's card sets its own, then
/// the pack's terms beside the pack's mark. A row that names no offer keeps the caption and the terms. The whole
/// card is the tap, and no button stands for it: it lands on the pane the pack stands on for its reader, which
/// the chevron says in words for VoiceOver.
struct PackUpdateCard: View {
    let message: ChatMessage
    let pack: PackRef
    /// Where the tap lands, in words ("Open my sessions", "Open my coaching").
    let openLabel: String
    let onOpen: () -> Void

    var body: some View {
        BookingCardSurface(identifier: AccessibilityIdentifiers.packUpdateCard(message.id),
                           openLabel: openLabel,
                           onOpen: onOpen) {
            Text(pack.updateTitle ?? AppBranding.Coaches.PackUpdate.updated)
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
            if let offer = pack.offerLine {
                title(offer)
                    .font(.body)
            }
            if let terms = pack.termsLine {
                Label(terms, systemImage: DesignTokens.Symbols.playerPack)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    /// The offer alone, in bold: the line a session's card has where its sentence is the offer.
    private func title(_ offer: String) -> Text {
        BookingCardSentence.text(person: message.shownSenderName, offer: offer) { _, offer in offer }
    }
}

#if DEBUG
#Preview {
    let price = Price(amount: 210, currencyCode: "EUR")
    let events: [PackEvent] = [.requested, .approved, .closed]
    ContentScreen {
        VStack(spacing: DesignTokens.Spacing.md) {
            ForEach(Array(events.enumerated()), id: \.offset) { index, event in
                let pack = PackRef(packId: "p1",
                                   coachId: "coach",
                                   offerName: "Private lesson",
                                   sessions: 5,
                                   price: price,
                                   event: event,
                                   closedBy: event == .closed ? .coach : nil)
                let message = ChatMessage(id: "m\(index)",
                                          groupId: "d1",
                                          senderUserId: "coach",
                                          senderName: "Marta",
                                          kind: .packUpdate,
                                          sentAt: .now,
                                          pack: pack)
                PackUpdateCard(message: message,
                               pack: pack,
                               openLabel: AppBranding.Coaches.PackUpdate.open(.mySessions),
                               onOpen: {})
            }
        }
        .padding()
    }
}
#endif
