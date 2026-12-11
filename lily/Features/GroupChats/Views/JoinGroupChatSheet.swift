import SwiftUI

/// What an invite link opens, over whatever is on screen: the chat's mark, name and size, and Join chat, since a link
/// alone joins nothing. Someone already in the chat is offered Open chat; a chat with no room says so and keeps the
/// button off; a link that no longer works says that and closes. The link names nothing of the chat, so the sheet is
/// bare while it is read, and what the read brings fades in.
struct JoinGroupChatSheet: View {
    @State private var viewModel: JoinGroupChatViewModel
    private let errorCenter: ErrorCenter
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    private typealias Copy = AppBranding.GroupChats

    init(viewModel: JoinGroupChatViewModel, errorCenter: ErrorCenter) {
        _viewModel = State(initialValue: viewModel)
        self.errorCenter = errorCenter
    }

    var body: some View {
        NavigationStack {
            ContentScreen {
                content
                    .arrivalFade(on: viewModel.state.phase)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { closeButton }
            }
        }
        // Half is room enough for a name and a button; the accessibility type sizes need the whole sheet.
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        .lilyFormSheet(errorCenter: errorCenter, lockedWhile: viewModel.isJoining)
        .task { await viewModel.load() }
        .onChange(of: viewModel.joinedChat) { _, chat in
            if chat != nil { dismiss() }
        }
    }

    @ViewBuilder private var content: some View {
        switch viewModel.state {
        case .loading:
            LoadingSpace()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .ready(let preview):
            invitation(to: preview)
        case .dead:
            EmptyStateView(symbolName: DesignTokens.Symbols.inviteLink,
                           title: Copy.InviteLink.deadTitle,
                           message: Copy.InviteLink.deadMessage,
                           actionTitle: AppBranding.Forms.close) { dismiss() }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier(AccessibilityIdentifiers.joinChatDead)
        case .failed:
            let failure = ErrorMessageMapper.message(for: .inviteLinkUnavailable)
            EmptyStateView.loadFailed(title: failure.title,
                                      message: failure.body,
                                      actionTitle: AppBranding.Groups.tryAgain) {
                Task { await viewModel.load() }
            }
        }
    }

    /// The chat as its Chats row marks it, with the one action pinned under it.
    private func invitation(to preview: GroupChatInvitePreview) -> some View {
        ScrollView {
            VStack {
                DetailHeader(symbolName: DesignTokens.Symbols.groupChat,
                             tint: .secondary,
                             title: preview.name,
                             caption: preview.caption,
                             status: preview.isClosedToCaller ? Copy.chatFull : nil)
            }
            .padding(DesignTokens.Layout.detailMargin)
            .readableColumn()
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) { joinBar(for: preview) }
    }

    /// Join chat, Open chat for someone already in, and off with the reason over it while the chat has no room.
    private func joinBar(for preview: GroupChatInvitePreview) -> some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            if preview.isClosedToCaller {
                Text(Copy.hint(for: .tooManyPeople))
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            AsyncButton(preview.isMember ? Copy.InviteLink.open : Copy.InviteLink.join, action: joinAction(for: preview))
                .lilyProminentButton()
                .accessibilityIdentifier(AccessibilityIdentifiers.joinChatSubmit)
        }
        .padding(.horizontal, DesignTokens.Layout.detailMargin)
        .padding(.vertical, DesignTokens.Spacing.md)
        .readableColumn()
    }

    /// `nil` keeps the button off while the chat has no room; a join that is out leaves the button as it is, and the
    /// view model drops a second tap.
    private func joinAction(for preview: GroupChatInvitePreview) -> (() async -> Void)? {
        guard !preview.isClosedToCaller else { return nil }
        return { await viewModel.join() }
    }

    /// The bar's way out, worded and drawn as every other sheet's; off while a join is out, like the swipe, so its
    /// outcome is never left unknown.
    private var closeButton: some View {
        Button(AppBranding.Forms.close, role: .cancel) { dismiss() }
            .lilyToolbarTextButton()
            .disabled(viewModel.isJoining)
            .accessibilityIdentifier(AccessibilityIdentifiers.joinChatClose)
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    let url = GroupChatInviteLink.url(carrying: MockGroupChatFixtures.morningRunnersToken)
    if let link = url.flatMap(GroupChatInviteLink.init(url:)) {
        JoinGroupChatSheet(viewModel: dependencies.makeJoinGroupChatViewModel(for: link) { _ in },
                           errorCenter: dependencies.errorCenter)
    }
}
