import SwiftUI

/// The offer's story: one statement a page under the mark, swiped or stepped through with "Continue", which leads
/// on to the plans after the last; "Skip" goes there at once, from every page but the last, where "Continue" does
/// the same. The dots say where the story stands.
struct PaywallStoryView: View {
    @Bindable var viewModel: PaywallViewModel
    @Environment(\.motion) private var motion

    private typealias Copy = AppBranding.Premium

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $viewModel.storyIndex) {
                ForEach(viewModel.story.indices, id: \.self) { index in
                    page(viewModel.story[index], greets: index == 0 && viewModel.offer == .welcome)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            footer
        }
    }

    /// The mark stands on the page's middle line and the words hang under it, two halves of equal height, so the
    /// mark and the headline keep their place whatever a page, or a language, has to say. `greets` puts the
    /// welcome over the mark: the first page of the offer made to a new account.
    private func page(_ page: PaywallStoryPage, greets: Bool) -> some View {
        VStack(spacing: DesignTokens.Spacing.xl) {
            VStack(spacing: DesignTokens.Spacing.xl) {
                if greets {
                    Text(Copy.welcomeKicker)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                PremiumMark(size: DesignTokens.Layout.premiumHeroMark)
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
            VStack(spacing: DesignTokens.Spacing.sm) {
                Text(page.title)
                    .font(LilyTheme.Fonts.sectionTitle)
                    .tracking(DesignTokens.Typography.titleTracking)
                Text(page.body)
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .frame(maxHeight: .infinity, alignment: .top)
        }
        .padding(.horizontal, DesignTokens.Layout.detailMargin)
        .accessibilityElement(children: .combine)
    }

    private var footer: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            dots
            Button(Copy.proceed) {
                withAnimation(motion.allowsMovement ? .smooth(duration: DesignTokens.Duration.normal) : nil) {
                    viewModel.proceed()
                }
            }
            .lilyProminentButton()
            .accessibilityIdentifier(AccessibilityIdentifiers.premiumContinue)
            // Its room stays on the last page, where it would say what "Continue" does: the button does not move.
            Button(Copy.skip, action: viewModel.skip)
                .lilyTextButton()
                .accessibilityIdentifier(AccessibilityIdentifiers.premiumSkip)
                .opacity(isLastPage ? 0 : 1)
                .disabled(isLastPage)
                .accessibilityHidden(isLastPage)
        }
        .padding(.horizontal, DesignTokens.Layout.detailMargin)
        .padding(.bottom, DesignTokens.Spacing.md)
    }

    private var isLastPage: Bool { viewModel.storyIndex == viewModel.story.indices.last }

    /// Where the story stands; the pages say it to VoiceOver themselves.
    private var dots: some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            ForEach(viewModel.story.indices, id: \.self) { index in
                let isCurrent = index == viewModel.storyIndex
                Capsule()
                    .fill(Color.lilyInk.opacity(isCurrent ? 1 : DesignTokens.Opacity.premiumDotRest))
                    .frame(width: isCurrent ? DesignTokens.Layout.premiumDotCurrent : DesignTokens.Layout.premiumDot,
                           height: DesignTokens.Layout.premiumDot)
            }
        }
        .animation(motion.allowsMovement ? .snappy(duration: DesignTokens.Duration.fast) : nil, value: viewModel.storyIndex)
        .accessibilityHidden(true)
    }
}
