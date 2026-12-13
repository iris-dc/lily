import SwiftUI

/// The flow's first step: what coaching on iskra comes to, as four plain statements, so nobody starts filling a
/// form without knowing what follows. Nothing is asked here, so Next is always on, and a caller who cancels has
/// typed nothing to be asked about.
struct CoachIntroPage: View {
    let wizard: CoachWizardModel
    let onCancel: () -> Void

    var body: some View {
        WizardStepScaffold(wizard: wizard, step: CoachWizardStep.intro, fadesIntoBar: true, onCancel: onCancel) {
            VStack(spacing: DesignTokens.Spacing.md) {
                ForEach(CoachIntroStatement.allCases, id: \.self) { statement in
                    CoachIntroCard(statement: statement)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachWizardIntro)
        }
    }
}

/// One statement: its mark in the accent beside a title and a line, read as one.
private struct CoachIntroCard: View {
    let statement: CoachIntroStatement

    var body: some View {
        GlassCard {
            Label {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                    Text(statement.title)
                        .font(LilyTheme.Fonts.itemTitle)
                    Text(statement.message)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } icon: {
                Image(systemName: statement.symbolName)
                    .foregroundStyle(Color.lilyAccent)
            }
            // One column for the four marks, so the titles start on one line whatever a mark's width.
            .labelStyle(.iconColumn)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    ContentScreen {
        NavigationStack {
            CoachIntroPage(wizard: dependencies.makeCoachWizardModel()) {}
        }
    }
}
