import SwiftUI

/// An offer's packs in its editor, under the price: up to three rows, each a number of sessions on a stepper and
/// the whole pack's price in the offer's own currency, with what the pack comes to under it ("5 sessions for €180
/// · save 10%") or, in its place, what keeps the row from being saved. Under the rows stands what the list itself
/// breaks, then the way to add a row, or that the list is full. Nothing at all for an offer without a price, which
/// has no packs; rows left on an offer whose price was taken away stay, to be removed, and the list says so.
struct CoachOfferPacksSection: View {
    @Binding var draft: CoachOfferDraft

    private typealias Copy = AppBranding.Coaches.CoachPacks

    var body: some View {
        if draft.showsPacks {
            DetailSection(title: Copy.title) {
                ForEach(draft.packs) { pack in
                    CoachOfferPackRow(pack: binding(to: pack),
                                      currencyCode: draft.currencyCode,
                                      note: draft.packNote(under: pack),
                                      onRemove: { draft.removePack(id: pack.id) })
                }
                listNote
                if draft.canAddPack {
                    Button(action: { draft.addPack() }, label: { Label(Copy.add, systemImage: DesignTokens.Symbols.create) })
                        .lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)
                        .accessibilityIdentifier(AccessibilityIdentifiers.coachOfferPackAdd)
                }
                Text(Copy.caption)
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, DesignTokens.Spacing.xs)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachOfferPacks)
        }
    }

    /// A row's pack by its number in the draft, not by its place in the list: a field that is still being
    /// edited while its row is removed reads the row as it last was and writes nothing.
    private func binding(to pack: OfferPackDraft) -> Binding<OfferPackDraft> {
        Binding(get: { draft.packs.first { $0.id == pack.id } ?? pack },
                set: { changed in
                    guard let index = draft.packs.firstIndex(where: { $0.id == pack.id }) else { return }
                    draft.packs[index] = changed
                })
    }

    /// What the list itself breaks, worded as an issue; else, once the list is full, that it is, quietly.
    @ViewBuilder private var listNote: some View {
        if let issue = draft.packListIssue {
            ValidationHint(Copy.message(for: issue))
                .font(LilyTheme.Fonts.caption)
                .padding(.horizontal, DesignTokens.Spacing.xs)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachOfferPacksNote)
        } else if draft.packsAreFull {
            Text(Copy.limit)
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, DesignTokens.Spacing.xs)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachOfferPacksNote)
        }
    }
}

/// One pack's row in an offer's editor: how many sessions on a stepper, the whole pack's price in the events'
/// price field beside the offer's currency, the way to take the row off, and under the card the row's line.
private struct CoachOfferPackRow: View {
    @Binding var pack: OfferPackDraft
    /// The offer's currency, which its packs are priced in.
    let currencyCode: String
    /// What stands under the card: what the pack comes to, or what keeps the row from being saved.
    let note: CoachOfferPackNote?
    let onRemove: () -> Void

    private typealias Copy = AppBranding.Coaches.CoachPacks

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            GlassCard {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                    Stepper(value: $pack.sessions, in: AppConfig.Coaches.packSessionsRange) {
                        Text(Copy.sessions(pack.sessions))
                            .monospacedDigit()
                    }
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachOfferPackSessions(pack.id))
                    HStack(spacing: DesignTokens.Spacing.xs) {
                        Text(Copy.price)
                        Spacer()
                        PriceAmountField(text: $pack.priceText,
                                         placeholder: Price.inputText(.zero),
                                         currencyCode: currencyCode,
                                         label: Copy.price,
                                         identifier: AccessibilityIdentifiers.coachOfferPackPrice(pack.id),
                                         currencyIdentifier: AccessibilityIdentifiers.coachOfferPackCurrency(pack.id))
                    }
                    removal
                }
            }
            line
                .padding(.horizontal, DesignTokens.Spacing.xs)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachOfferPackLine(pack.id))
        }
    }

    /// The card's last line takes the room of its words alone, so the space under them is the card's own
    /// padding; the button drawn over that room keeps its finger-sized hit area, which reaches over the spacing
    /// above the words and into the padding under them.
    private var removal: some View {
        Text(Copy.remove)
            .font(LilyTheme.Fonts.caption)
            .hidden()
            .accessibilityHidden(true)
            .overlay(alignment: .leading) {
                Button(Copy.remove, action: onRemove)
                    .lilyTextButton(font: LilyTheme.Fonts.caption)
                    .fixedSize()
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachOfferPackRemove(pack.id))
            }
    }

    /// The summary quietly, an issue in the shared hint look: the accent on its mark, never on the words.
    @ViewBuilder private var line: some View {
        switch note {
        case .summary(let summary):
            Text(summary.line)
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        case .issue(let issue):
            ValidationHint(Copy.message(for: issue))
                .font(LilyTheme.Fonts.caption)
        case nil:
            EmptyView()
        }
    }
}

#if DEBUG
#Preview {
    @Previewable @State var draft = CoachOfferDraft(offer: CoachOffer(name: "Lesson",
                                                                      minutes: 60,
                                                                      price: Price(amount: 40, currencyCode: "EUR"),
                                                                      packs: MockCoachFixtures.callerLessonPacks),
                                                    currencyCode: "EUR")
    ContentScreen {
        ScrollView {
            CoachOfferPacksSection(draft: $draft)
                .padding(DesignTokens.Layout.screenMargin)
        }
    }
}
#endif
