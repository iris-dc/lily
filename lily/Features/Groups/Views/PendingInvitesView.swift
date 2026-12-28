import SwiftUI

/// Opens the pending invites of a group from its menu; the group's id is the push's identity.
nonisolated struct PendingInvitesDestination: Hashable, Identifiable {
    let group: SportGroup

    var id: String { group.id }
}

/// The invites of a group that nobody answered yet, for its owner and admins: who was invited, by whom and until
/// when, each row with its Withdraw, which asks first in a centered alert. Room is kept while the list loads, and
/// a group with nothing pending says so.
struct PendingInvitesView: View {
    /// `@State`, not a `let`: a re-render of the presenter re-runs the destination closure with a fresh model,
    /// which would replace the loaded list; the first one survives.
    @State private var viewModel: PendingInvitesViewModel
    /// The invite about to be withdrawn, while the question is up.
    @State private var withdrawing: PendingInvite?

    private typealias Copy = AppBranding.Groups.PendingInvites

    init(viewModel: PendingInvitesViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ContentScreen {
            content
                .arrivalFade(on: viewModel.content.phase)
        }
        .navigationTitle(Copy.title)
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
        .task { await viewModel.load() }
        .alert(item: $withdrawing,
               title: { Copy.withdrawConfirmation(name: $0.inviteeName) },
               actions: { invite in
                   Button(Copy.withdraw, role: .destructive) {
                       Task { await viewModel.withdraw(invite) }
                   }
                   Button(AppBranding.Forms.cancel, role: .cancel) {}
               },
               message: { _ in })
    }

    @ViewBuilder private var content: some View {
        switch viewModel.content {
        case .loading:
            LoadingSpace()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            EmptyStateView.loadFailed(title: Copy.loadFailedTitle,
                                      message: AppBranding.Groups.loadFailedMessage,
                                      actionTitle: AppBranding.Groups.tryAgain) {
                Task { await viewModel.load() }
            }
        case .empty:
            EmptyStateView(symbolName: DesignTokens.Symbols.pendingInvites,
                           title: Copy.emptyTitle,
                           message: Copy.emptyMessage)
        case .invites:
            rows
        }
    }

    private var rows: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(viewModel.invites) { invite in
                    PendingInviteRow(invite: invite) { withdrawing = invite }
                    AvatarRowDivider()
                }
            }
            .padding(DesignTokens.Layout.detailMargin)
            .readableColumn()
            // A container's identifier would otherwise stamp every row; the rows keep theirs.
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.pendingInvitesList)
        }
        .refreshable { await viewModel.load() }
    }
}

/// One pending invite: the invitee's mark and name, who sent it and until when it stands on a line each, and Withdraw.
struct PendingInviteRow: View {
    let invite: PendingInvite
    let onWithdraw: () -> Void

    var body: some View {
        ConversationRow(captions: invite.captions(formattingDatesWith: LilyTheme.DateStyles.date),
                        avatar: AvatarCircle(initials: invite.inviteeName.initials, size: DesignTokens.Layout.avatarMedium),
                        title: { Text(invite.inviteeName) },
                        trailing: { withdrawButton })
        // A container first: an identifier on a bare stack is stamped on every element inside it, the button's included.
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.pendingInvite(invite.inviteeUserId))
    }

    private var withdrawButton: some View {
        Button(AppBranding.Groups.PendingInvites.withdraw, action: onWithdraw)
            .lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)
            .accessibilityIdentifier(AccessibilityIdentifiers.pendingInviteWithdraw(invite.inviteeUserId))
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        PendingInvitesView(viewModel: dependencies.makePendingInvitesViewModel(for: MockGroupFixtures.make(now: .now)[2]))
    }
}
#endif
