import SwiftUI

/// The plans: a picker of the periods on sale and the amount the plan in view is billed as the page's one large
/// figure, which the App Store requires to be the most prominent price; what a month of it comes to and what it
/// saves stand under it, smaller. At the foot the trial, the button that hands over to the store's own sheet, what
/// is charged and when in the store's amount, and the links the store asks a subscription's page to carry; the way
/// out is the bar's close button. While the plans are read the page waits; a store with nothing to sell says so.
struct PaywallPlansView: View {
    @Bindable var viewModel: PaywallViewModel
    /// The way out of a page that has nothing to sell.
    let onClose: () -> Void
    let onLegal: (LegalDocument) -> Void

    private typealias Copy = AppBranding.Premium

    var body: some View {
        Group {
            switch viewModel.plansPhase {
            case .arrived:
                // Whole on the page while it fits; at the type sizes where it does not, it scrolls, so the
                // billing line and the links under the button are never squeezed away.
                ViewThatFits(in: .vertical) {
                    plans
                    ScrollView { plans }
                }
            case .failed, .gone:
                unavailable
            case .waiting:
                LoadingSpace()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .arrivalFade(on: viewModel.plansPhase)
    }

    private var plans: some View {
        VStack(spacing: DesignTokens.Spacing.xl) {
            // The subscription's name stands on the page that sells it, which the store asks for.
            VStack(spacing: DesignTokens.Spacing.sm) {
                Text(Copy.name)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(Copy.plansTitle)
                    .font(LilyTheme.Fonts.sectionTitle)
                    .tracking(DesignTokens.Typography.titleTracking)
            }
            .padding(.top, DesignTokens.Spacing.xl)
            .accessibilityElement(children: .combine)
            Picker(Copy.planPicker, selection: $viewModel.selectedPlanID) {
                ForEach(viewModel.pickerPlans) { plan in
                    Text(plan.name).tag(Optional(plan.id))
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier(AccessibilityIdentifiers.premiumPlanPicker)
            Spacer(minLength: 0)
            if let plan = viewModel.selectedPlan {
                price(of: plan)
            }
            Spacer(minLength: 0)
            if let plan = viewModel.selectedPlan {
                purchase(of: plan)
            }
        }
        .padding(.horizontal, DesignTokens.Layout.detailMargin)
        .padding(.bottom, DesignTokens.Spacing.sm)
    }

    /// The billed amount, large; a month of it and the saving under it. The two lines under the figure keep their
    /// room on a plan that has neither, so the figure stands still when the picker moves.
    private func price(of plan: PremiumPlan) -> some View {
        VStack(spacing: DesignTokens.Spacing.sm) {
            Text(plan.displayPrice)
                .font(LilyTheme.Fonts.headline)
                .tracking(DesignTokens.Typography.titleTracking)
                .accessibilityIdentifier(AccessibilityIdentifiers.premiumPrice)
            // In ink: it belongs to the billed figure, and what a month comes to stays the quieter line.
            if let note = plan.periodNote {
                Text(note)
                    .font(.subheadline)
            }
            Text(plan.breakdown ?? Copy.perMonth)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .opacity(plan.breakdown == nil ? 0 : 1)
                .accessibilityHidden(plan.breakdown == nil)
            Text(Copy.saving(viewModel.saving ?? 0))
                .lilyChip()
                .opacity(viewModel.saving == nil ? 0 : 1)
                .accessibilityHidden(viewModel.saving == nil)
        }
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
    }

    private func purchase(of plan: PremiumPlan) -> some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            if let trial = plan.trialLine {
                Text(trial)
                    .font(LilyTheme.Fonts.itemTitle)
            }
            AsyncButton(plan.buyTitle) { await viewModel.buy() }
                .lilyProminentButton()
                .accessibilityIdentifier(AccessibilityIdentifiers.premiumBuy)
            if let note = viewModel.isPending ? Copy.pending : plan.billingNote {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            links
        }
    }

    /// Restore, the terms and the privacy policy: quiet, but each a full-height target.
    /// Side by side while the three fit on a line; under each other in a longer language or at a large type
    /// size, where a row would break them inside their words.
    private var links: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: DesignTokens.Spacing.lg) { linkButtons }
            VStack(spacing: DesignTokens.Spacing.xs) { linkButtons }
        }
        .lilyTextButton(font: .footnote, color: .secondary)
    }

    @ViewBuilder private var linkButtons: some View {
        AsyncButton(Copy.restore) { await viewModel.restore() }
            .accessibilityIdentifier(AccessibilityIdentifiers.premiumRestore)
        Button(Copy.terms) { onLegal(.terms) }
            .accessibilityIdentifier(AccessibilityIdentifiers.premiumTerms)
        Button(Copy.privacy) { onLegal(.privacy) }
            .accessibilityIdentifier(AccessibilityIdentifiers.premiumPrivacy)
    }

    private var unavailable: some View {
        EmptyStateView(symbolName: DesignTokens.Symbols.premium,
                       title: Copy.unavailable,
                       message: Copy.tryLater,
                       actionTitle: Copy.close,
                       action: onClose)
    }
}
