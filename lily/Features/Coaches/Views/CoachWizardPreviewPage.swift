import SwiftUI

/// The flow's last step, a look before going live: the coach as a player will find them, drawn by the views that
/// will draw them (Find's card, a coach page's prices with the packs each offer lists, and its place in words:
/// the venue with its meeting point, or that the place is to be agreed) from the coach the draft would
/// make, then the general hours in words, and chips that lead back to the page each part was set on. Its button
/// sends the draft.
struct CoachPreviewPage: View {
    let wizard: CoachWizardModel
    let onCancel: () -> Void

    private typealias Copy = AppBranding.Coaches.Become

    var body: some View {
        WizardStepScaffold(wizard: wizard, step: CoachWizardStep.preview, fadesIntoBar: true, onCancel: onCancel) {
            if let coach = wizard.preview() {
                CoachCard(coach: coach)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachPreviewCard)
                if !coach.offers.isEmpty {
                    CoachPricesSection(offers: coach.offers)
                }
                place(of: coach)
            }
            hours
            waysBack
        }
    }

    /// The place in words, as a coach's page has it: the venue, with the meeting point when one was typed, or
    /// the line that stands for a venue where the coach named none.
    private func place(of coach: Coach) -> some View {
        DetailSection(title: AppBranding.Events.Create.whereSection) {
            CoachPlaceCard(coach: coach)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachPreviewPlace)
        }
    }

    /// The weekly rules as the schedule words them, the days over against their hours; or that there are none.
    private var hours: some View {
        let format = SessionTimeFormat()
        let rules = wizard.editor.draft.weeklyHours
        return DetailSection(title: Copy.previewHours) {
            GlassCard {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                    if rules.isEmpty {
                        Text(AppBranding.Coaches.Hours.none)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    ForEach(Array(rules.enumerated()), id: \.offset) { _, rule in
                        row(rule, format: format)
                    }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachPreviewHours)
        }
    }

    /// The hours at the trailing edge while they fit beside the days, under them otherwise, as a price stands
    /// to its offer.
    private func row(_ rule: WeeklyHours, format: SessionTimeFormat) -> some View {
        let days = Text(format.weekdays(rule.days))
            .font(LilyTheme.Fonts.itemTitle)
        let times = Text(format.hours(from: rule.from, to: rule.to))
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .monospacedDigit()
        return ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Spacing.md) {
                days
                Spacer(minLength: DesignTokens.Spacing.sm)
                times.fixedSize()
            }
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                days
                times
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// The ways back: each chip pops to the step its part was set on, and Next leads here again.
    private var waysBack: some View {
        FlowLayout(spacing: DesignTokens.Spacing.md, rowSpacing: 0) {
            ChoiceChip(title: Copy.editProfile, isSelected: false) { wizard.pop(to: .about) }
                .accessibilityIdentifier(AccessibilityIdentifiers.coachPreviewEditProfile)
            ChoiceChip(title: Copy.editOffers, isSelected: false) { wizard.pop(to: .offers) }
                .accessibilityIdentifier(AccessibilityIdentifiers.coachPreviewEditOffers)
            ChoiceChip(title: Copy.editHours, isSelected: false) { wizard.pop(to: .hours) }
                .accessibilityIdentifier(AccessibilityIdentifiers.coachPreviewEditHours)
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    ContentScreen {
        NavigationStack {
            CoachPreviewPage(wizard: dependencies.makeCoachWizardModel()) {}
        }
    }
}
#endif
