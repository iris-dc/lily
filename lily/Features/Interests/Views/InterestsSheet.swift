import SwiftUI

/// The interests editor Profile opens: the page's picker under a line on what the choice is for, Save in the bar,
/// over the shared `DraftSheet`.
struct InterestsSheet: View {
    let viewModel: InterestsViewModel
    let errorCenter: ErrorCenter

    private typealias Copy = AppBranding.Interests

    var body: some View {
        DraftSheet(viewModel: viewModel,
                   title: Copy.title,
                   submitTitle: Copy.save,
                   cancelIdentifier: AccessibilityIdentifiers.profileInterestsCancel,
                   submitIdentifier: AccessibilityIdentifiers.profileInterestsSave,
                   errorCenter: errorCenter) { model in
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

#Preview {
    let dependencies = AppDependencies.makeMock()
    InterestsSheet(viewModel: dependencies.makeInterestsViewModel(), errorCenter: dependencies.errorCenter)
}
