import SwiftUI

/// A group chat's invite link, from its info screen: the link in full, Share and Copy, the line that says whom it
/// lets in, and for the owner the reset behind a confirmation. Every member opens it; the link the session holds
/// is there at once (and gives way to a new one if the backend says it joins no longer), else one is asked for
/// as the sheet comes up and fades in with all that stands under it, and a failed ask leaves a retry in its place.
/// A reset that went unanswered leaves the same retry, which makes the reset again, at this opening and the next.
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
        if let request = viewModel.shareRequest {
            loaded(request)
        } else if viewModel.loadFailed {
            EmptyStateView.inviteLinkFailed { await viewModel.retry() }
        } else {
            LoadingSpace()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    /// The link with its line, Share and Copy, and the owner's reset as a text action under them.
    private func loaded(_ request: ShareRequest) -> some View {
        ScrollView {
            VStack(spacing: DesignTokens.Spacing.md) {
                LinkShareCard(request: request,
                              note: Copy.note,
                              labels: LinkShareLabels(share: Copy.share, copy: Copy.copy, copied: Copy.copied),
                              identifiers: Self.linkIdentifiers,
                              isCopied: viewModel.justCopied,
                              onCopy: { await viewModel.copy() })
                if viewModel.canReset {
                    Button(Copy.reset) { resetRequest = ResetRequest() }
                        .lilyTextButton()
                        .disabled(viewModel.isResetting)
                        .accessibilityIdentifier(AccessibilityIdentifiers.inviteLinkReset)
                }
            }
            .padding(DesignTokens.Layout.detailMargin)
            .readableColumn()
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private static let linkIdentifiers = LinkShareIdentifiers(link: AccessibilityIdentifiers.inviteLinkValue,
                                                              share: AccessibilityIdentifiers.inviteLinkShare,
                                                              copy: AccessibilityIdentifiers.inviteLinkCopy)
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    GroupChatInviteLinkSheet(viewModel: dependencies.makeGroupChatInviteLinkViewModel(
        for: MockGroupChatFixtures.fridayPadel(now: .now)),
                             errorCenter: dependencies.errorCenter)
}
#endif
