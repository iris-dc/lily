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
                    StatementCard(symbol: statement.symbolName, title: statement.title, message: statement.message)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachWizardIntro)
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    ContentScreen {
        NavigationStack {
            CoachIntroPage(wizard: dependencies.makeCoachWizardModel()) {}
        }
    }
}
#endif
