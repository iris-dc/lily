import SwiftUI

/// Event detail, meetup-like: the sport, the title and the date centered on top, then the facts with the map of the
/// place under them, the People card (who hosts and who is going, each row opening the full list) and what the host
/// wrote. The join/leave control sits in the pinned bottom bar with the chat and invite shortcuts, so the one thing
/// to do is always in reach; the toolbar's menu manages the event (the host's Edit). The view model decides what the
/// control is, whose names show and whether the caller may edit; this only draws it and asks for its forms
/// (`eventDetailForms`). The chat is pushed on this stack, so Back returns here.
struct EventDetailView: View {
    @State private var viewModel: EventDetailViewModel
    @State private var isEditing = false
    @State private var isInviting = false
    @Environment(\.dismiss) private var dismiss
    private let dependencies: AppDependencies

    private typealias Copy = AppBranding.People

    init(viewModel: EventDetailViewModel, dependencies: AppDependencies) {
        _viewModel = State(initialValue: viewModel)
        self.dependencies = dependencies
    }

    private var event: SportEvent { viewModel.event }

    var body: some View {
        @Bindable var viewModel = viewModel
        return ContentScreen {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                    DetailHeader(symbolName: event.type.symbolName,
                                 title: event.title,
                                 caption: headerCaption,
                                 status: viewModel.participation == .hosting ? AppBranding.hostingNotice : nil)
                    DetailSection(title: Copy.detailsSection) {
                        EventFactsCard(event: event)
                        EventLocationMap(location: event.location, symbolName: event.type.symbolName)
                    }
                    if let group = event.group {
                        HostedInCard(group: group)
                    }
                    peopleSection
                    aboutSection
                }
                .padding(DesignTokens.Layout.detailMargin)
                .readableColumn()
                .detailMorph(on: ContentKey(event: event, participants: viewModel.participants))
            }
        }
        .navigationTitle(event.title)
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
        .pinnedBottomBar { actionBar }
        .toolbar {
            if viewModel.canEdit {
                ToolbarItem(placement: .topBarTrailing) { EventMenu(onEdit: { isEditing = true }) }
            }
        }
        .task {
            viewModel.recordViewed()
            await viewModel.loadParticipants()
        }
        // A game changed somewhere else while this one is up (the host took somebody out, the caller's place in
        // its group or in the game ended): it is read again.
        .task(id: dependencies.eventChanges.version) { await viewModel.followChanges() }
        // Cancelled, or a private group's game the caller is out of: there is nothing left to show here.
        .onChange(of: viewModel.isGone) {
            if viewModel.isGone { dismiss() }
        }
        .chatDestination(item: $viewModel.openedRoom, dependencies: dependencies)
        .eventDetailForms(editing: $isEditing, inviting: $isInviting, of: viewModel, dependencies: dependencies)
    }

    /// When it starts and, when known, when it ends: the line under the title.
    private var headerCaption: String {
        let start = event.startsAt.formatted(LilyTheme.DateStyles.dateTime)
        guard let untilText else { return start }
        return AppBranding.Groups.caption([start, untilText])
    }

    /// "Until 20:30" when the game ends on the start's own day, the full date otherwise; nothing without a finish.
    private var untilText: String? {
        guard let endsAt = event.endsAt else { return nil }
        let sameDay = Calendar.current.isDate(endsAt, inSameDayAs: event.startsAt)
        return AppBranding.Events.until(endsAt.formatted(sameDay ? LilyTheme.DateStyles.time : LilyTheme.DateStyles.dateTime))
    }

    /// One card, one row: who hosts over how many are going, the first circles beside it; it opens the full list for
    /// signed-in callers (names are members-level information, so guests get the facts alone).
    private var peopleSection: some View {
        let host = Tombstone.displayName(event.hostName, deleted: event.deleted)
        return DetailSection(title: Copy.peopleSection) {
            GlassCard {
                PeopleSummaryRow(title: Copy.hostedBy(name: host),
                                 caption: Copy.going(max(event.participantCount - 1, 0)),
                                 names: [host] + going.map(\.displayName),
                                 photos: [viewModel.participants.first(where: \.isHost)?.avatar] + going.map(\.avatar),
                                 titleMark: event.deleted == true ? Tombstone.symbol : nil,
                                 destination: peopleDestination,
                                 identifier: AccessibilityIdentifiers.peopleRow)
            }
        }
    }

    private var peopleDestination: EventPeopleDestination? {
        viewModel.showsParticipants ? EventPeopleDestination(event: event) : nil
    }

    /// The first joined players for the Going stack; the host leads their own row. The count is the event's own minus
    /// the host, so it matches the pushed Going section and is right before the roster has answered.
    private var going: [EventParticipant] {
        viewModel.participants.filter { !$0.isHost }
    }

    /// What the host wrote: the description and who they are looking for; nothing draws without either.
    @ViewBuilder private var aboutSection: some View {
        if event.description != nil || event.lookingFor != nil {
            DetailSection(title: Copy.aboutSection) {
                GlassCard {
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                        if let description = event.description {
                            Text(description).font(.body)
                        }
                        if let lookingFor = event.lookingFor {
                            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                                Text(AppBranding.Events.lookingForTitle)
                                    .font(LilyTheme.Fonts.caption)
                                    .foregroundStyle(.secondary)
                                Text(lookingFor).font(.body)
                            }
                        }
                    }
                }
            }
        }
    }

    /// The join/leave control as the primary with chat and invite as quiet circles; where the caller has nothing to
    /// join or leave (the host, a player of a game that started) the chat takes the primary slot as "Open chat",
    /// the invite where the chat is not offered (`DetailBarPrimary`), the same for a past game and a coming one.
    /// The host's line reads in the header, and nothing mounts when the caller has nothing to do here (a guest on
    /// a started game). A landed write morphs the bar: the primary cross-fades (Join into Leave), the circles scale
    /// in as the layout slides, and the bar itself fades when it comes or goes.
    private var actionBar: some View {
        barButtons
            .detailMorph(on: BarKey(participation: viewModel.participation, permissions: viewModel.permissions))
    }

    @ViewBuilder private var barButtons: some View {
        let permissions = viewModel.permissions
        if barPrimary != .none {
            DetailActionBar {
                if permissions.canOpenChat, barPrimary != .chat {
                    Button {
                        Task { await viewModel.openChat() }
                    } label: {
                        Image(systemName: DesignTokens.Symbols.chat)
                    }
                    .lilyGlassIconButton()
                    .accessibilityLabel(AppBranding.Groups.openChat)
                    .accessibilityIdentifier(AccessibilityIdentifiers.eventActionChat)
                    .detailBarIconTransition()
                }
                if permissions.canInvite, barPrimary != .invite {
                    Button {
                        isInviting = true
                    } label: {
                        Image(systemName: DesignTokens.Symbols.invite)
                    }
                    .lilyGlassIconButton()
                    .accessibilityLabel(AppBranding.Groups.invite)
                    .accessibilityIdentifier(AccessibilityIdentifiers.eventActionInvite)
                    .detailBarIconTransition()
                }
            } primary: {
                switch barPrimary {
                case .action: participationControl
                case .chat: openChatButton
                case .invite: inviteButton
                case .none: EmptyView()
                }
            }
        }
    }

    private var barPrimary: DetailBarPrimary {
        DetailBarPrimary(offersAction: viewModel.participation.offersAction,
                         canOpenChat: viewModel.permissions.canOpenChat,
                         canInvite: viewModel.permissions.canInvite)
    }

    /// The chat as the bar's primary; it keeps the circle's identifier, being the same action in the other slot.
    private var openChatButton: some View {
        Button {
            Task { await viewModel.openChat() }
        } label: {
            DetailBarPrimaryLabel(title: AppBranding.Groups.openChat, systemImage: DesignTokens.Symbols.chat)
        }
        .lilyProminentButton()
        .accessibilityLabel(AppBranding.Groups.openChat)
        .accessibilityIdentifier(AccessibilityIdentifiers.eventActionChat)
    }

    /// The invite as the bar's primary, where neither a join nor the chat is offered (the detail opened from the chat).
    private var inviteButton: some View {
        Button {
            isInviting = true
        } label: {
            DetailBarPrimaryLabel(title: AppBranding.Groups.invite, systemImage: DesignTokens.Symbols.invite)
        }
        .lilyProminentButton()
        .accessibilityLabel(AppBranding.Groups.invite)
        .accessibilityIdentifier(AccessibilityIdentifiers.eventActionInvite)
    }

    /// What the bar draws, as one value: a change animates the bar's reshuffle.
    private struct BarKey: Equatable {
        let participation: Participation
        let permissions: EventPermissions
    }

    /// What the cards draw, as one value: a landed write animates their reshuffle (the People row's stack growing,
    /// the capacity panel, a title rewrapping) instead of snapping.
    private struct ContentKey: Equatable {
        let event: SportEvent
        let participants: [EventParticipant]
    }
}

/// The control the bar draws, apart from the struct for its size limit.
private extension EventDetailView {
    @ViewBuilder var participationControl: some View {
        switch viewModel.participation {
        case .hidden, .hosting:
            EmptyView()
        case .join:
            AsyncButton(AppBranding.joinAction) { await viewModel.join() }
                .lilyProminentButton()
        case .leave:
            AsyncButton(AppBranding.leaveAction) { await viewModel.leave() }
                .lilyGlassButton()
        case .full:
            AsyncButton(AppBranding.eventFullAction)
                .lilyProminentButton()
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        EventDetailView(viewModel: dependencies.makeEventDetailViewModel(for: MockEventFixtures.make(now: .now, count: 1)[0],
                                                                         onChange: { _ in }),
                        dependencies: dependencies)
    }
}
#endif
