import SwiftUI

/// The interests editor Profile pushes: the page's picker under a line on what the choice is for, Save in the bar,
/// over the shared `DraftScreen`.
struct InterestsScreen: View {
    let viewModel: InterestsViewModel

    private typealias Copy = AppBranding.Interests

    var body: some View {
        DraftScreen(viewModel: viewModel,
                    title: Copy.title,
                    submitTitle: Copy.save,
                    submitIdentifier: AccessibilityIdentifiers.profileInterestsSave) { model in
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                    Text(Copy.footer)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    InterestsPicker(offered: model.offered, isSelected: model.isSelected, toggle: model.toggle)
                }
                .padding(DesignTokens.Layout.screenMargin)
                .readableColumn()
            }
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        InterestsScreen(viewModel: dependencies.makeInterestsViewModel())
    }
}
#endif
