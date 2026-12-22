import SwiftUI

/// The redesigned detail's blocks: the centered header, the place card, the People card and the pinned action bar.
/// In an extension so the view's main file keeps the wiring alone.
extension GroupDetailView {
    private typealias People = AppBranding.People

    /// The group's mark (its sport, or the generic mark when it has none), its name, and what it is in one line:
    /// visibility and size.
    var header: some View {
        DetailHeader(symbolName: group.type?.symbolName ?? DesignTokens.Symbols.groups,
                     tint: group.type == nil ? .secondary : .sport,
                     title: group.name,
                     caption: Copy.caption([group.visibility.displayName, Copy.members(group.memberCount)]),
                     status: viewModel.access == .inviteOnly ? Copy.inviteOnly : nil)
    }

    /// Where the group plays, with the distance when the position is known; a group without a place has no card.
    @ViewBuilder var detailsSection: some View {
        if let location = group.location {
            DetailSection(title: People.detailsSection) {
                GlassCard {
                    PlaceLine(name: location.name,
                              distance: group.distance(from: events.userLocation)?.roadText())
                }
            }
        }
    }

    /// One card, one row: who runs the group over its size, the first members' circles beside it (the owner leads the
    /// roster); it opens the roster for whoever may see it.
    var peopleSection: some View {
        DetailSection(title: People.peopleSection) {
            GlassCard {
                PeopleSummaryRow(title: People.organisedBy(name: group.ownerName),
                                 caption: Copy.members(group.memberCount),
                                 names: members?.members.map(\.displayName) ?? [],
                                 photos: members?.members.map(\.avatar) ?? [],
                                 destination: membersDestination,
                                 identifier: AccessibilityIdentifiers.peopleRow)
            }
        }
    }

    @ViewBuilder var aboutSection: some View {
        if let description = group.description {
            DetailSection(title: People.aboutSection) {
                GlassCard {
                    Text(description).font(.body)
                }
            }
        }
    }

    private var membersDestination: GroupMembersDestination? {
        viewModel.showsRoster ? GroupMembersDestination(group: group) : nil
    }

    /// Everything a member does in the group, each its own button: invite, create a game and create a tournament as
    /// quiet circles, then the one main thing: members open the chat, outsiders join (a guest through sign-in), and
    /// whoever cannot act is told why in the header (a group with no button for the caller mounts no bar). None of
    /// it repeats in the toolbar menu, which manages the group. A landed join morphs the bar: the primary
    /// cross-fades, the circles scale in as the layout slides, and the bar itself fades when it comes or goes.
    var actionBar: some View {
        Group {
            if viewModel.showsActionBar {
                buttonsBar
            }
        }
        .detailMorph(on: BarKey(access: viewModel.access,
                                canInvite: viewModel.access.canInvite(in: group),
                                canCreate: viewModel.access.canCreateEvents(in: group),
                                showsChat: viewModel.showsOpenChat))
    }

    private var buttonsBar: some View {
        DetailActionBar {
            if viewModel.access.canInvite(in: group) {
                Button {
                    presentedSheet = .invite
                } label: {
                    Image(systemName: DesignTokens.Symbols.invite)
                }
                .lilyGlassIconButton()
                .accessibilityLabel(Copy.invite)
                .accessibilityIdentifier(AccessibilityIdentifiers.groupInvite)
                .detailBarIconTransition()
            }
            if viewModel.access.canCreateEvents(in: group) {
                Button {
                    presentCreateEvent()
                } label: {
                    Image(systemName: DesignTokens.Symbols.addEvent)
                }
                .lilyGlassIconButton()
                .accessibilityLabel(Copy.createGame)
                .accessibilityIdentifier(AccessibilityIdentifiers.groupCreateEvent)
                .detailBarIconTransition()
            }
            if canCreateTournaments {
                Button {
                    presentCreateTournament()
                } label: {
                    Image(systemName: DesignTokens.Symbols.tournament)
                }
                .lilyGlassIconButton()
                .accessibilityLabel(AppBranding.Tournaments.Create.menuItem)
                .accessibilityIdentifier(AccessibilityIdentifiers.groupCreateTournament)
                .detailBarIconTransition()
            }
        } primary: {
            primaryControl
        }
    }

    /// Whoever may create games here may host a tournament here, while the feature is on.
    private var canCreateTournaments: Bool {
        AppConfig.FeatureFlags.tournaments && viewModel.access.canCreateEvents(in: group)
    }

    /// What the bar draws, as one value: a change animates the bar's reshuffle.
    private struct BarKey: Equatable {
        let access: GroupAccess
        let canInvite: Bool
        let canCreate: Bool
        let showsChat: Bool
    }

    @ViewBuilder private var primaryControl: some View {
        switch viewModel.access {
        case .member, .conversation, .room, .groupChat:
            if viewModel.showsOpenChat {
                Button {
                    viewModel.openChat()
                } label: {
                    DetailBarPrimaryLabel(title: Copy.openChat, systemImage: DesignTokens.Symbols.chat)
                }
                .lilyProminentButton()
                .accessibilityLabel(Copy.openChat)
                .accessibilityIdentifier(AccessibilityIdentifiers.groupOpenChat)
            }
        case .canJoin:
            AsyncButton(Copy.joinGroup) { await viewModel.join() }
                .lilyProminentButton()
                .accessibilityIdentifier(AccessibilityIdentifiers.groupJoin)
        case .guest:
            Button(Copy.joinGroup) { presentedSheet = .signIn }
                .lilyProminentButton()
                .accessibilityIdentifier(AccessibilityIdentifiers.groupJoin)
        case .inviteOnly:
            EmptyView()
        case .full:
            AsyncButton(Copy.groupFull)
                .lilyProminentButton()
                .accessibilityIdentifier(AccessibilityIdentifiers.groupJoin)
        }
    }
}
