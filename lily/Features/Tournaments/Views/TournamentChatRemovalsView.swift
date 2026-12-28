import SwiftUI

/// The players the organiser took out of a started tournament's chat, opened from the detail's menu: who and when,
/// each row with its Let back, which asks first in a centered alert and says that the player rejoins by themselves
/// and is told nothing. Reads the detail's own view model, so a removal taken back here is gone from the roster's
/// menus too. Room is kept while the list loads; a list that could not be read offers another try, and an
/// organiser who took nobody out is told what the page is for.
struct TournamentChatRemovalsView: View {
    let viewModel: TournamentDetailViewModel
    @State private var confirmation: TournamentConfirmation?

    private typealias Copy = AppBranding.Tournaments.Room

    var body: some View {
        ContentScreen {
            content
                .arrivalFade(on: viewModel.roomRemovals != nil || viewModel.roomRemovalsUnavailable)
        }
        .navigationTitle(Copy.removals)
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
        .task { await viewModel.readRoomRemovals() }
        .alert(item: $confirmation,
               title: { $0.title(name: viewModel.name) },
               actions: { confirmation in
                   Button(confirmation.buttonTitle) {
                       Task { await viewModel.confirmRoom(confirmation) }
                   }
                   Button(AppBranding.Forms.cancel, role: .cancel) {}
               },
               message: { confirmation in
                   if let message = confirmation.message(entries: "") {
                       Text(message)
                   }
               })
    }

    @ViewBuilder private var content: some View {
        if let removals = viewModel.roomRemovals {
            if removals.isEmpty {
                EmptyStateView(symbolName: DesignTokens.Symbols.chatRemovals,
                               title: Copy.noRemovalsTitle,
                               message: Copy.noRemovalsMessage)
            } else {
                rows(removals)
            }
        } else if viewModel.roomRemovalsUnavailable {
            EmptyStateView.loadFailed(title: Copy.removalsLoadFailedTitle,
                                      message: AppBranding.Groups.loadFailedMessage,
                                      actionTitle: AppBranding.Groups.tryAgain) {
                Task { await viewModel.readRoomRemovals() }
            }
        } else {
            LoadingSpace()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func rows(_ removals: [RoomRemoval]) -> some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(removals) { removal in
                    ChatRemovalRow(removal: removal) { confirmation = .letBackIntoRoom(removal) }
                    AvatarRowDivider()
                }
            }
            .padding(DesignTokens.Layout.detailMargin)
            .readableColumn()
            // A container's identifier would otherwise stamp every row; the rows keep theirs.
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.tournamentChatRemovalsList)
        }
        .refreshable { await viewModel.readRoomRemovals() }
    }
}

/// One player the organiser took out of the chat: their mark and name, when they went out of it, and Let back.
struct ChatRemovalRow: View {
    let removal: RoomRemoval
    let onLetBack: () -> Void

    var body: some View {
        ConversationRow(caption: removal.caption(formattingDatesWith: LilyTheme.DateStyles.date),
                        avatar: AvatarCircle(initials: removal.displayName.initials, size: DesignTokens.Layout.avatarMedium),
                        title: { Text(removal.displayName) },
                        trailing: { letBackButton })
        // A container first: an identifier on a bare stack is stamped on every element inside it, the button's included.
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.tournamentChatRemoval(removal.userId))
    }

    private var letBackButton: some View {
        Button(AppBranding.Tournaments.Room.letBack, action: onLetBack)
            .lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)
            .accessibilityIdentifier(AccessibilityIdentifiers.tournamentChatRemovalLetBack(removal.userId))
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    let destination = MockTournamentFixtures.make(now: .now)[1].tournament.destination
    NavigationStack {
        TournamentChatRemovalsView(viewModel: dependencies.makeTournamentDetailViewModel(for: destination) { _ in })
    }
}
#endif
