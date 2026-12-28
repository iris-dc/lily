import SwiftUI

/// The ground of a page pushed either on the become-a-coach flow's stack, where it stays transparent over the
/// shell's one aurora, or on the Coaches stack, where it is a content screen of its own with the tab bar hidden.
struct CoachEditorGround<Content: View>: View {
    let standsInWizard: Bool
    @ViewBuilder let content: () -> Content

    var body: some View {
        if standsInWizard {
            content()
                .containerBackground(Color.clear, for: .navigation)
        } else {
            ContentScreen(content: content)
                .hidesTabBarOnCompact()
                .tint(Color.lilyAccent)
        }
    }
}

/// A coach's offers as rows, each a name over its length and price, with the packs it lists under them, and
/// opening its editor, and under the rows the way to add one, or why there is none. The wizard's step and the
/// Offers page behind the dashboard both draw it; what a row pushes is the caller's, since each stack takes its
/// own values.
struct CoachOffersList<Route: Hashable>: View {
    let offers: [CoachOffer]
    let canAdd: Bool
    /// What a row pushes for the offer with this id; `nil` asks for a new offer's editor.
    let route: (String?) -> Route

    private typealias Copy = AppBranding.Coaches.Offers

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            ForEach(offers) { offer in
                GlassNavigationRow(value: route(offer.id), identifier: AccessibilityIdentifiers.coachOfferRow(offer.id)) {
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                        Text(offer.name)
                        Group {
                            Text(offer.termsText)
                            ForEach(CoachOfferPackSummary.summaries(of: offer)) { pack in
                                Text(pack.line)
                            }
                        }
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    }
                    .multilineTextAlignment(.leading)
                }
            }
            if canAdd {
                NavigationLink(value: route(nil)) {
                    Label(Copy.add, systemImage: DesignTokens.Symbols.create)
                }
                .lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachOfferAdd)
            } else {
                Text(Copy.limit)
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// One offer's editor: its name, its length on a slider from the shortest to the longest session in the backend's
/// steps with the length spelled beside it, its price in the events' price field (empty is free) and, for an
/// offer with a price, the packs it lists (`CoachOfferPacksSection`). Save hands the offer to the caller, which
/// keeps it in a draft or saves the coach, and the page leaves once that stands; an offer with a pack that breaks
/// a rule has no Save.
struct CoachOfferEditorPage: View {
    @State private var draft: CoachOfferDraft
    @State private var isBusy = false
    /// The draft as the page opened with it: a stored offer has nothing to save until something changed.
    private let opened: CoachOfferDraft
    @FocusState private var isNameFocused: Bool
    @Environment(\.dismiss) private var dismiss
    private let isNew: Bool
    private let canDelete: Bool
    private let standsInWizard: Bool
    /// Why the coach's last save of an offer was refused, shown under the fields.
    private let refusal: String?
    private let save: (CoachOffer) async -> Bool
    private let delete: () async -> Bool
    /// Told what the page holds whenever it changes, by a host that may have to make the page again.
    private var onTyped: ((CoachOfferDraft) -> Void)?

    private typealias Copy = AppBranding.Coaches.Offers

    /// `typed` is what an earlier instance of this page held, which a page made again starts from.
    init(draft: CoachOfferDraft,
         typed: CoachOfferDraft? = nil,
         isNew: Bool,
         canDelete: Bool,
         standsInWizard: Bool,
         refusal: String? = nil,
         save: @escaping (CoachOffer) async -> Bool,
         delete: @escaping () async -> Bool) {
        _draft = State(initialValue: typed ?? draft)
        opened = draft
        self.isNew = isNew
        self.canDelete = canDelete
        self.standsInWizard = standsInWizard
        self.refusal = refusal
        self.save = save
        self.delete = delete
    }

    var body: some View {
        CoachEditorGround(standsInWizard: standsInWizard) {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                    nameField
                    lengthCard
                    priceCard
                    // The offer's own line stays under its fields; each pack's stands under its row.
                    WizardIssueHint(message: draft.issues.first.map(Copy.message(for:)) ?? refusal)
                    CoachOfferPacksSection(draft: $draft)
                    if !isNew { deletion }
                }
                .padding(DesignTokens.Layout.screenMargin)
                .readableColumn()
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .navigationTitle(isNew ? Copy.newTitle : Copy.editTitle)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(isBusy)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                ToolbarSubmitButton(title: isNew ? AppBranding.GroupChats.add : AppBranding.Events.Edit.save,
                                    isEnabled: draft.offer != nil && (isNew || draft != opened),
                                    action: submit)
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachOfferSave)
            }
        }
        .onAppear { isNameFocused = isNew }
        .onChange(of: draft) { onTyped?(draft) }
    }

    private var nameField: some View {
        TextField(Copy.namePlaceholder, text: $draft.name)
            .textInputAutocapitalization(.sentences)
            .focused($isNameFocused)
            .submitLabel(.done)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachOfferName)
            .lilyField()
    }

    /// The length's name with the value the slider stands on beside it, and the slider under them at full width.
    private var lengthCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Spacing.sm) {
                    Text(Copy.length)
                    Spacer(minLength: 0)
                    Text(CoachOffer.lengthText(minutes: Int(draft.sliderMinutes)))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .accessibilityIdentifier(AccessibilityIdentifiers.coachOfferLengthValue)
                }
                Slider(value: $draft.sliderMinutes, in: lengthRange, step: Double(AppConfig.Coaches.offerMinutesStep))
                    .accessibilityLabel(Copy.length)
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachOfferLength)
            }
        }
    }

    /// The way to delete the offer, or, on a coach's only offer, why there is none, said as the page's other
    /// quiet lines are: in from the cards' edge, where the price's and the packs' lines start.
    @ViewBuilder private var deletion: some View {
        if canDelete {
            AsyncButton(action: remove, label: { Label(Copy.delete, systemImage: DesignTokens.Symbols.delete) })
                .lilyTextButton()
                .accessibilityIdentifier(AccessibilityIdentifiers.coachOfferDelete)
        } else {
            Text(Copy.lastOffer)
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, DesignTokens.Spacing.xs)
        }
    }

    private var lengthRange: ClosedRange<Double> {
        let minutes = AppConfig.Coaches.offerMinutesRange
        return Double(minutes.lowerBound)...Double(minutes.upperBound)
    }

    /// The price in the events' trailing field, empty or zero meaning free; the symbol is the inline currency menu,
    /// seeded with the user's currency.
    private var priceCard: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            GlassCard {
                HStack(spacing: DesignTokens.Spacing.xs) {
                    Text(Copy.price)
                    Spacer()
                    PriceAmountField(text: $draft.priceText,
                                     placeholder: AppBranding.Events.Create.pricePlaceholder,
                                     currencyCode: draft.currencyCode,
                                     label: Copy.price,
                                     identifier: AccessibilityIdentifiers.coachOfferPrice,
                                     currencyIdentifier: AccessibilityIdentifiers.coachOfferPriceCurrency,
                                     currencySelection: $draft.currencyCode)
                }
            }
            Text(AppBranding.Coaches.Page.paidOnTheSpot)
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, DesignTokens.Spacing.xs)
        }
    }

    /// The page leaves once the delete stands; a second tap while a write is out is dropped.
    private func remove() async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        if await delete() { dismiss() }
    }

    /// A second tap while the save is out is dropped; the page leaves only once the offer stands.
    private func submit() async {
        guard !isBusy, let offer = draft.offer else { return }
        isBusy = true
        defer { isBusy = false }
        if await save(offer) { dismiss() }
    }
}

extension CoachOfferEditorPage {
    /// The page over an editor's draft, for the offer with `offerID` or a new one: a save and a delete are the
    /// editor's single edits, kept in the draft of someone who is no coach yet and stored at once for a coach.
    init(editor: CoachProfileEditor,
         offerID: String?,
         standsInWizard: Bool,
         typed: CoachOfferDraft? = nil,
         onTyped: ((CoachOfferDraft) -> Void)? = nil) {
        self.init(draft: editor.offerDraft(id: offerID),
                  typed: typed,
                  isNew: offerID == nil,
                  canDelete: editor.draft.canRemoveOffer,
                  standsInWizard: standsInWizard,
                  refusal: editor.refusal.map(AppBranding.Coaches.Become.message(for:)),
                  save: { offer in await editor.apply { $0.put(offer) } },
                  delete: {
                      await editor.apply { draft in
                          if let offerID { draft.removeOffer(id: offerID) }
                      }
                  })
        self.onTyped = onTyped
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        CoachOfferEditorPage(draft: CoachOfferDraft(currencyCode: "EUR"),
                             isNew: true,
                             canDelete: false,
                             standsInWizard: false,
                             save: { _ in true },
                             delete: { true })
    }
}
#endif
