import SwiftUI

/// The page a new account sees once: what are you into, the picker, Skip in the bar and Continue pinned under the
/// picker, which fades out above it. Drawn by the root over the shell, not presented, so it never competes with a
/// sheet for the presentation; closing (saved or skipped) settles the prompt, which takes it away. Errors reach the
/// root's popup, which draws above it.
struct InterestsOnboardingScreen: View {
    @State private var viewModel: InterestsViewModel
    private let prompt: InterestsPrompt

    private typealias Copy = AppBranding.Interests

    init(viewModel: InterestsViewModel, prompt: InterestsPrompt) {
        _viewModel = State(initialValue: viewModel)
        self.prompt = prompt
    }

    var body: some View {
        NavigationStack {
            ContentScreen {
                VStack(spacing: 0) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                            ScreenTitle(text: Copy.question, subtitle: Copy.caption)
                            InterestsPicker(offered: viewModel.offered,
                                            isSelected: viewModel.isSelected,
                                            toggle: viewModel.toggle)
                        }
                        .padding(DesignTokens.Layout.screenMargin)
                        .padding(.bottom, DesignTokens.Layout.pinnedBarFadeHeight)
                        .readableColumn()
                    }
                    // The mask reaches under the navigation bar, where the list scrolls on; only its bottom edge fades.
                    .mask { BottomEdgeFade().ignoresSafeArea(edges: .top) }
                    continueBar
                }
                // The page can follow the email form's keyboard on its way down; the pinned button must not ride it.
                .ignoresSafeArea(.keyboard, edges: .bottom)
            }
            // `.contain` first, or the identifier stamps every child and overrides theirs.
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.interestsPage)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    AsyncButton(Copy.skip) { await viewModel.skip() }
                        .lilyToolbarTextButton()
                        .accessibilityIdentifier(AccessibilityIdentifiers.interestsSkip)
                }
            }
        }
        .onChange(of: viewModel.isDone) {
            if viewModel.isDone { prompt.settle() }
        }
        // An answer saved elsewhere takes the page away without a close: the session is settled all the same.
        .onDisappear { prompt.settle() }
    }

    private var continueBar: some View {
        DraftSubmitButton(title: Copy.proceed,
                          isEnabled: viewModel.canContinue || viewModel.isSubmitting,
                          sizing: .flexible,
                          controlSize: .large) { await viewModel.submit() }
            .accessibilityIdentifier(AccessibilityIdentifiers.interestsContinue)
            .padding(.horizontal, DesignTokens.Layout.screenMargin)
            .padding(.vertical, DesignTokens.Spacing.md)
            .readableColumn()
    }
}

/// A mask that lets a scrolling list fade out at its bottom edge, into the bar pinned under it, instead of being cut
/// in a line there.
private struct BottomEdgeFade: View {
    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
            LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: DesignTokens.Layout.pinnedBarFadeHeight)
        }
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    InterestsOnboardingScreen(viewModel: dependencies.makeInterestsViewModel(), prompt: dependencies.interestsPrompt)
}
