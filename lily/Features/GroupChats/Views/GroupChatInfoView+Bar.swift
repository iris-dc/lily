import SwiftUI

/// The info screen's pinned bar: what a member does in the chat. The chat is the primary when this screen was not
/// reached from it, with adding people and the invite link as quiet icons beside it; reached from the chat, adding
/// people is the primary and the link the icon; a chat with no room left keeps the link alone, as the primary. A
/// caller offered none of them gets no bar.
extension GroupChatInfoView {
    private typealias Copy = AppBranding.GroupChats

    /// What the bar draws, as one value: a change animates its reshuffle.
    private struct BarKey: Equatable {
        let canAddPeople: Bool
        let canShareInviteLink: Bool
        let showsChat: Bool
    }

    var actionBar: some View {
        Group {
            if viewModel.detail.showsOpenChat {
                DetailActionBar {
                    if viewModel.canAddPeople { addPeopleIcon }
                    if viewModel.canShareInviteLink { inviteLinkIcon }
                } primary: {
                    openChatButton
                }
            } else if viewModel.canAddPeople {
                DetailActionBar {
                    if viewModel.canShareInviteLink { inviteLinkIcon }
                } primary: {
                    primaryButton(Copy.addPeople,
                                  systemImage: DesignTokens.Symbols.addPeople,
                                  identifier: AccessibilityIdentifiers.groupChatAddPeople) { presentedSheet = .addPeople }
                }
            } else if viewModel.canShareInviteLink {
                DetailActionBar {} primary: {
                    primaryButton(Copy.InviteLink.action,
                                  systemImage: DesignTokens.Symbols.inviteLink,
                                  identifier: AccessibilityIdentifiers.groupChatInviteLink) { presentedSheet = .inviteLink }
                }
            }
        }
        .detailMorph(on: BarKey(canAddPeople: viewModel.canAddPeople,
                                canShareInviteLink: viewModel.canShareInviteLink,
                                showsChat: viewModel.detail.showsOpenChat))
    }

    private var addPeopleIcon: some View {
        iconButton(Copy.addPeople,
                   systemImage: DesignTokens.Symbols.addPeople,
                   identifier: AccessibilityIdentifiers.groupChatAddPeople) { presentedSheet = .addPeople }
    }

    private var inviteLinkIcon: some View {
        iconButton(Copy.InviteLink.action,
                   systemImage: DesignTokens.Symbols.inviteLink,
                   identifier: AccessibilityIdentifiers.groupChatInviteLink) { presentedSheet = .inviteLink }
    }

    private var openChatButton: some View {
        primaryButton(AppBranding.Groups.openChat,
                      systemImage: DesignTokens.Symbols.chat,
                      identifier: AccessibilityIdentifiers.groupChatOpenChat) { viewModel.detail.openChat() }
    }

    private func iconButton(_ title: String,
                            systemImage: String,
                            identifier: String,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
        }
        .lilyGlassIconButton()
        .accessibilityLabel(title)
        .accessibilityIdentifier(identifier)
        .detailBarIconTransition()
    }

    private func primaryButton(_ title: String,
                               systemImage: String,
                               identifier: String,
                               action: @escaping () -> Void) -> some View {
        Button(action: action) {
            DetailBarPrimaryLabel(title: title, systemImage: systemImage)
        }
        .lilyProminentButton()
        .accessibilityLabel(title)
        .accessibilityIdentifier(identifier)
    }
}
