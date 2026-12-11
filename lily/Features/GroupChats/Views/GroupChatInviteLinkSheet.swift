import SwiftUI

/// A group chat's invite link, from its info screen: the link in full, Share and Copy, the line that says whom it
/// lets in, and for the owner the reset behind a confirmation. Every member opens it; the link is read as the sheet
/// comes up and fades in with all that stands under it, and a failed read leaves a retry in its place.
struct GroupChatInviteLinkSheet: View {
    @State private var viewModel: GroupChatInviteLinkViewModel
    @State private var resetRequest: ResetRequest?
    private let errorCenter: ErrorCenter
    @Environment(\.dismiss) private var dismiss

    private typealias Copy = AppBranding.GroupChats.InviteLink

    /// The reset, waiting for its confirmation.
    private struct ResetRequest {}

    init(viewModel: GroupChatInviteLinkViewModel, errorCenter: ErrorCenter) {
        _viewModel = State(initialValue: viewModel)
        self.errorCenter = errorCenter
    }

    var body: some View {
        NavigationStack {
            ContentScreen {
                content
                    .arrivalFade(on: viewModel.phase)
            }
            .navigationTitle(Copy.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    // Off while a reset is out, like the swipe: the link on screen may be dead by then.
                    Button(AppBranding.done) { dismiss() }
                        .lilyToolbarTextButton()
                        .disabled(viewModel.isResetting)
                        .accessibilityIdentifier(AccessibilityIdentifiers.inviteLinkDone)
                }
            }
            .tint(Color.lilyAccent)
            .task { await viewModel.load() }
        }
        .lilyFormSheet(errorCenter: errorCenter, lockedWhile: viewModel.isResetting)
        .alert(item: $resetRequest,
               title: { _ in Copy.resetConfirmation },
               actions: { _ in
                   Button(Copy.reset, role: .destructive) {
                       Task { await viewModel.reset() }
                   }
                   Button(AppBranding.Forms.cancel, role: .cancel) {}
               },
               message: { _ in Text(Copy.resetMessage) })
    }

    /// Follows `viewModel.phase`, which the fade between the three is keyed by.
    @ViewBuilder private var content: some View {
        if let link = viewModel.link {
            loaded(link)
        } else if viewModel.loadFailed {
            let failure = ErrorMessageMapper.message(for: .inviteLinkUnavailable)
            EmptyStateView.loadFailed(title: failure.title,
                                      message: failure.body,
                                      actionTitle: AppBranding.Groups.tryAgain) {
                Task { await viewModel.load() }
            }
        } else {
            LoadingSpace()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func loaded(_ link: URL) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                GlassCard {
                    // Wraps rather than truncates, and breaks anywhere rather than hyphenating: a link cut in the
                    // middle of its token, or shown with a hyphen it does not hold, is no link. Copy and Share
                    // carry the link itself, so the shown text is not selectable.
                    Text(link.absoluteString.breakingAnywhere)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel(link.absoluteString)
                        .accessibilityIdentifier(AccessibilityIdentifiers.inviteLinkValue)
                }
                Text(Copy.note)
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, DesignTokens.Spacing.xs)
                actions(for: link)
                    .padding(.top, DesignTokens.Spacing.sm)
            }
            .padding(DesignTokens.Layout.detailMargin)
            .readableColumn()
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    /// Share as the call to action, Copy as its quiet sibling, and the owner's reset as a text action under them.
    private func actions(for link: URL) -> some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            GlassEffectContainer(spacing: DesignTokens.Spacing.md) {
                VStack(spacing: DesignTokens.Spacing.md) {
                    ShareLink(item: link) {
                        Label(Copy.share, systemImage: DesignTokens.Symbols.share)
                    }
                    .lilyProminentButton()
                    .accessibilityIdentifier(AccessibilityIdentifiers.inviteLinkShare)
                    AsyncButton(action: { await viewModel.copy() }, label: { copyLabel })
                        .lilyGlassButton(labelColor: .lilyInk)
                        .accessibilityIdentifier(AccessibilityIdentifiers.inviteLinkCopy)
                }
            }
            if viewModel.canReset {
                Button(Copy.reset) { resetRequest = ResetRequest() }
                    .lilyTextButton()
                    .disabled(viewModel.isResetting)
                    .accessibilityIdentifier(AccessibilityIdentifiers.inviteLinkReset)
            }
        }
    }

    /// Says "Copied" in place for a moment, so the copy needs no popup.
    private var copyLabel: some View {
        Label(viewModel.justCopied ? Copy.copied : Copy.copy,
              systemImage: viewModel.justCopied ? DesignTokens.Symbols.copied : DesignTokens.Symbols.copy)
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    GroupChatInviteLinkSheet(viewModel: dependencies.makeGroupChatInviteLinkViewModel(
        for: MockGroupChatFixtures.fridayPadel(now: .now)),
                             errorCenter: dependencies.errorCenter)
}
