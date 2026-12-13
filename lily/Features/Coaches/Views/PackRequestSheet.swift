import SwiftUI

/// "Get a pack", the one sheet of a coach's page: who the pack is asked of and for which offer, how many sessions
/// for how much and what that saves, three plain lines about how a pack works, and the one button. The view model
/// sends the request; a refusal shows in the popup mounted here. Once the request went through, the sheet turns
/// into "Request sent" (`PackRequestSentPage`) in one fade; Done there, or a swipe down, closes it, and the view
/// model leads on.
struct PackRequestSheet: View {
    let viewModel: PackRequestViewModel
    let errorCenter: ErrorCenter
    @Environment(\.dismiss) private var dismiss

    private typealias Copy = AppBranding.Coaches.PlayerPacks

    private var isSent: Bool { viewModel.sent != nil }

    var body: some View {
        NavigationStack {
            ContentScreen {
                page
                    .arrivalFade(on: isSent)
            }
            // "Request sent" carries its own title; the bar stays, so nothing moves under the fade.
            .navigationTitle(isSent ? "" : Copy.getPack)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !isSent {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(AppBranding.Forms.cancel, role: .cancel) { dismiss() }
                            .lilyToolbarTextButton()
                            .disabled(viewModel.isRequesting)
                    }
                }
            }
            .tint(Color.lilyAccent)
        }
        .lilyFormSheet(errorCenter: errorCenter, lockedWhile: viewModel.isRequesting)
        // However the sheet goes (Done, a swipe, Cancel, the page under it), the view model hears of it once.
        .onDisappear { viewModel.sheetClosed() }
    }

    @ViewBuilder private var page: some View {
        if let sent = viewModel.sent {
            PackRequestSentPage(pack: sent) {
                viewModel.sheetClosed()
                dismiss()
            }
        } else {
            form
        }
    }

    private var form: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                summary
                terms
                submit
            }
            .padding(DesignTokens.Layout.screenMargin)
            .readableColumn()
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private var summary: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                Label(viewModel.coach.shownName, systemImage: DesignTokens.Symbols.profile)
                Label(AppBranding.Groups.caption([viewModel.offer.name, viewModel.offer.lengthText]),
                      systemImage: DesignTokens.Symbols.coachOffers)
                Label(viewModel.pack.termsLine, systemImage: DesignTokens.Symbols.playerPack)
                if let saving = viewModel.savingText {
                    Label(Copy.savingLine(saving), systemImage: DesignTokens.Symbols.price)
                }
            }
            .labelStyle(.iconColumn)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.packRequestSummary)
    }

    /// What to know before asking, each line said whole: who approves, how the pack is paid, and what becomes
    /// of a session that is called off.
    private var terms: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            term(Copy.approval(viewModel.coach.shownName))
            term(Copy.payment)
            term(Copy.goesBack)
        }
        .padding(.horizontal, DesignTokens.Spacing.xs)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.packRequestTerms)
    }

    /// The accent is on the mark, the words are quiet.
    private func term(_ text: String) -> some View {
        Label {
            Text(text)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: DesignTokens.Symbols.chosen)
                .foregroundStyle(Color.lilyAccent)
                .accessibilityHidden(true)
        }
        .font(.subheadline)
        .labelStyle(.iconColumn)
        .multilineTextAlignment(.leading)
    }

    /// The button stays as it is while the request is out; the view model drops a second tap.
    private var submit: some View {
        AsyncButton(Copy.submit) { await viewModel.submit() }
            .lilyProminentButton()
            .accessibilityIdentifier(AccessibilityIdentifiers.packRequestSubmit)
    }
}

extension View {
    /// Presents "Get a pack" for `model` as the sheet of a page on a stack, and closes it when `coach`, the coach
    /// as that page now reads them, no longer offers the pack a request still to send asks for: the page behind
    /// shows what they offer instead.
    func packRequestSheet(_ model: Binding<PackRequestViewModel?>,
                          following coach: Coach?,
                          errorCenter: ErrorCenter) -> some View {
        sheet(item: model) { PackRequestSheet(viewModel: $0, errorCenter: errorCenter) }
            .onChange(of: coach) { _, fresh in
                if model.wrappedValue?.isOutdated(by: fresh) == true { model.wrappedValue = nil }
            }
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: false)
    if let marta = coaches[MockCoachFixtures.martaID], let offer = marta.offers.first, let pack = offer.listedPacks.first {
        Color.clear
            .sheet(isPresented: .constant(true)) {
                PackRequestSheet(viewModel: dependencies.makePackRequestViewModel(coach: marta, offer: offer, pack: pack),
                                 errorCenter: dependencies.errorCenter)
            }
    }
}
