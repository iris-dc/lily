import SwiftUI

/// An offer's packs under its price on a coach's page, one quiet row each: "Pack of 5 · €210 · save 6%". Where a
/// pack can be asked for, the whole row leads on to "Get a pack" and says so with a chevron, at the height a
/// finger needs; where it cannot (the coach's own page, a coach who paused, the flow's last look) it is a plain
/// line of its words' own height. No view at all for an offer without packs.
struct CoachOfferPackRows: View {
    let offer: CoachOffer
    /// What a row offers the caller; a guest's tap is the page's to turn into a sign-in.
    let offered: CoachPageOffer
    let onPick: (OfferPack) -> Void

    var body: some View {
        if !offer.listedPacks.isEmpty {
            // A row that can be tapped brings a finger's height with it: nothing more is put between two.
            VStack(alignment: .leading, spacing: offered == .none ? DesignTokens.Spacing.md : 0) {
                ForEach(offer.listedPacks, id: \.self) { pack in
                    row(pack)
                        .accessibilityIdentifier(AccessibilityIdentifiers.coachPagePack(offerID: offer.id,
                                                                                        sessions: pack.sessions))
                }
            }
        }
    }

    @ViewBuilder
    private func row(_ pack: OfferPack) -> some View {
        if offered == .none {
            // One element, so the row's identifier does not land on the mark and the words apart.
            line(pack)
                .accessibilityElement(children: .combine)
        } else {
            Button {
                onPick(pack)
            } label: {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    line(pack)
                    Spacer(minLength: DesignTokens.Spacing.sm)
                    Image(systemName: DesignTokens.Symbols.chevron)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: DesignTokens.Layout.controlHeight)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .lilyHoverable()
            .accessibilityLabel(offer.packRowLine(pack))
            .accessibilityHint(AppBranding.Coaches.PlayerPacks.getPack)
        }
    }

    /// The words are quiet and the mark beside them says what they are; a line that does not fit goes on to
    /// the next.
    private func line(_ pack: OfferPack) -> some View {
        CoachPriceNote(text: offer.packRowLine(pack), systemImage: DesignTokens.Symbols.playerPack)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// A quiet line of a coach's prices beside its mark, a pack of an offer or how the offers are paid. The mark
/// stands at the card's own edge, where the offers' names start, and the words on the icon column's text edge,
/// so the lines of both kinds start alike whatever their marks measure.
struct CoachPriceNote: View {
    let text: String
    let systemImage: String

    var body: some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: systemImage)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityHidden(true)
        }
        .labelStyle(.iconColumn)
    }
}

#if DEBUG
#Preview {
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: false)
    ContentScreen {
        if let marta = coaches[MockCoachFixtures.martaID] {
            CoachPricesSection(offers: marta.offers, packs: .open)
                .padding()
        }
    }
}
#endif
