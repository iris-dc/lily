import SwiftUI

/// The redesigned detail's blocks: the centered header with the outcome, the facts and People cards, the segments and
/// the pinned action bar. In an extension so the view's main file keeps the wiring alone.
extension TournamentDetailView {
    private typealias People = AppBranding.People

    /// Everything sits in the readable column except a bracket, which keeps the whole width and scrolls under both
    /// screen edges, its first column lined up with the text above it. A preview (the opener's copy, the fetch still
    /// out) draws the header, the facts and the People card, and keeps the room where the bracket and matches will be.
    func content(_ detail: TournamentDetail, isPreview: Bool) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                    header(detail.tournament)
                    detailsSection(detail.tournament)
                    peopleSection(detail, isPreview: isPreview)
                    if let team = viewModel.myTeam {
                        TournamentTeamCard(entry: team,
                                           viewModel: viewModel,
                                           teamSize: detail.tournament.teamSize,
                                           onInvite: { presentedSheet = .invite },
                                           onAddPlayer: { presentedSheet = .addPlayer(entryID: team.id) },
                                           onConfirm: { confirmation = $0 })
                    } else if showsTeamPlaceholder(for: detail.tournament, isPreview: isPreview) {
                        TournamentTeamPlaceholder()
                    }
                    aboutSection(detail.tournament)
                    if viewModel.permissions.showsEntries {
                        sectionPicker(detail.tournament)
                    }
                }
                .inReadableColumn()
                if viewModel.permissions.showsEntries {
                    if isPreview {
                        loadingSlot
                    } else {
                        segment(detail)
                            .segmentFade(on: section)
                    }
                }
            }
            .padding(.vertical, DesignTokens.Layout.detailMargin)
            .detailMorph(on: detail)
        }
        .onGeometryChange(for: CGFloat.self, of: \.size.width) { contentWidth = $0 }
        .refreshable { await viewModel.load(askedByReader: true) }
    }

    /// The facts with the map of the place under them.
    private func detailsSection(_ tournament: Tournament) -> some View {
        DetailSection(title: People.detailsSection) {
            TournamentFacts(tournament: tournament)
            EventLocationMap(location: tournament.location,
                             symbolName: tournament.type.symbolName,
                             identifier: AccessibilityIdentifiers.tournamentDetailMap)
        }
    }

    /// The caller's team is on its way: a previewed detail of a team tournament they entered, while the load is out.
    /// A failed load draws nothing there (the segment slot below offers Try again), never a card left empty.
    private func showsTeamPlaceholder(for tournament: Tournament, isPreview: Bool) -> Bool {
        isPreview && tournament.isTeam && tournament.hasEntered && !viewModel.previewLoadFailed
    }

    /// The sport, the name, and the format with the status in one line; the winner or the cancelled notice under it
    /// once there is one.
    private func header(_ tournament: Tournament) -> some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            DetailHeader(symbolName: tournament.type.symbolName,
                         title: tournament.name,
                         caption: AppBranding.Groups.caption([tournament.format.displayName,
                                                              tournament.status.displayName]),
                         status: callerStatus(in: tournament))
            TournamentOutcomeLine(tournament: tournament, winnerName: viewModel.winnerName)
        }
    }

    /// One card, one row: who organises the tournament over how many entries are in, the first entries' circles
    /// beside it; it opens the full list once the detail answered (where the organiser's row opens their profile).
    private func peopleSection(_ detail: TournamentDetail, isPreview: Bool) -> some View {
        let tournament = detail.tournament
        let organiser = Tombstone.displayName(tournament.organizerName, deleted: tournament.deleted)
        return DetailSection(title: People.peopleSection) {
            GlassCard {
                PeopleSummaryRow(title: People.organisedBy(name: organiser),
                                 caption: Copy.entries(viewModel.enteredCount,
                                                       of: tournament.maxEntries,
                                                       teamSize: tournament.teamSize),
                                 names: detail.registeredEntries.map(\.name),
                                 titleMark: tournament.deleted == true ? Tombstone.symbol : nil,
                                 destination: entriesDestination(tournament, isPreview: isPreview),
                                 identifier: AccessibilityIdentifiers.peopleRow)
            }
        }
    }

    /// The full list opens for signed-in callers once the entries are in; a preview has nothing to show yet.
    private func entriesDestination(_ tournament: Tournament, isPreview: Bool) -> TournamentPeopleDestination? {
        guard viewModel.permissions.showsEntries, !isPreview else { return nil }
        return TournamentPeopleDestination(destination: tournament.destination)
    }

    @ViewBuilder private func aboutSection(_ tournament: Tournament) -> some View {
        if let description = tournament.description {
            DetailSection(title: People.aboutSection) {
                GlassCard {
                    Text(description).font(.body)
                }
            }
        }
    }

    /// The enter/leave control as the primary with chat and invite as quiet circles; where the caller has nothing
    /// to enter or leave (playing, or registration closed) the chat takes the primary slot as "Open chat", the
    /// invite where the chat is not offered (`DetailBarPrimary`); the state reads in the header. A player who is
    /// out of a started tournament's chat finds "Rejoin chat" in that slot, where the chat was, never a chat that
    /// would not open. Nothing mounts for a caller with nothing to do here (a guest, an outsider once registration
    /// closed, a player the organiser took out of the chat). A landed entry morphs the bar: the primary
    /// cross-fades, the circles scale in as the layout slides, and the bar itself fades when it comes or goes.
    var actionBar: some View {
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
                    .accessibilityIdentifier(AccessibilityIdentifiers.tournamentActionChat)
                    .detailBarIconTransition()
                }
                if permissions.canInvite, barPrimary != .invite {
                    Button {
                        presentedSheet = .invite
                    } label: {
                        Image(systemName: DesignTokens.Symbols.invite)
                    }
                    .lilyGlassIconButton()
                    .accessibilityLabel(AppBranding.Groups.invite)
                    .accessibilityIdentifier(AccessibilityIdentifiers.tournamentActionInvite)
                    .detailBarIconTransition()
                }
            } primary: {
                switch barPrimary {
                case .action: primaryControl
                case .chat: openChatButton
                case .invite: inviteButton
                case .none: EmptyView()
                }
            }
        }
    }

    /// The way back into the chat is the caller's own action, like entering: it takes the slot the chat had.
    private var barPrimary: DetailBarPrimary {
        DetailBarPrimary(offersAction: viewModel.participation.offersAction || viewModel.permissions.canRejoinRoom,
                         canOpenChat: viewModel.permissions.canOpenChat,
                         canInvite: viewModel.permissions.canInvite)
    }

    /// The header's chip: what the caller is to the tournament (`TournamentCallerStanding`).
    private func callerStatus(in tournament: Tournament) -> String? {
        let standing = TournamentCallerStanding(tournament: tournament,
                                                role: viewModel.role,
                                                participation: viewModel.participation)
        return switch standing {
        case .organizing: Copy.organizingNotice
        case .entered: Copy.enteredNotice
        case .registrationClosed: Copy.registrationClosed
        case nil: nil
        }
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
        .accessibilityIdentifier(AccessibilityIdentifiers.tournamentActionChat)
    }

    /// The invite as the bar's primary, where neither an entry nor the chat is offered.
    private var inviteButton: some View {
        Button {
            presentedSheet = .invite
        } label: {
            DetailBarPrimaryLabel(title: AppBranding.Groups.invite, systemImage: DesignTokens.Symbols.invite)
        }
        .lilyProminentButton()
        .accessibilityLabel(AppBranding.Groups.invite)
        .accessibilityIdentifier(AccessibilityIdentifiers.tournamentActionInvite)
    }

    /// What the bar draws, as one value: a change animates the bar's reshuffle.
    private struct BarKey: Equatable {
        let participation: TournamentParticipation
        let permissions: TournamentPermissions
    }

    /// The way back into the chat of a started tournament, in the chat's slot and its shape; it keeps its look
    /// while the request runs, and the bar morphs to "Open chat" when the caller is back in.
    private var rejoinChatButton: some View {
        Button {
            Task { await viewModel.rejoinRoom() }
        } label: {
            DetailBarPrimaryLabel(title: Copy.Room.rejoin, systemImage: DesignTokens.Symbols.chat)
        }
        .lilyProminentButton()
        .accessibilityLabel(Copy.Room.rejoin)
        .accessibilityIdentifier(AccessibilityIdentifiers.tournamentRejoinChat)
    }

    /// The one thing the caller can do, as `TournamentParticipation` decides it; the states with nothing to do read
    /// why in the header, and a player out of the chat is offered the way back.
    @ViewBuilder private var primaryControl: some View {
        switch viewModel.participation {
        case .hidden, .entered, .registrationClosed:
            if viewModel.permissions.canRejoinRoom { rejoinChatButton }
        case .join:
            AsyncButton(Copy.join) { await viewModel.join() }
                .lilyProminentButton()
                .accessibilityIdentifier(AccessibilityIdentifiers.tournamentJoin)
        case .createTeam:
            Button(Copy.joinWithTeam) { presentedSheet = .teamName }
                .lilyProminentButton()
                .accessibilityIdentifier(AccessibilityIdentifiers.tournamentCreateTeam)
        case .leave:
            Button(Copy.leave) { confirmation = .leave }
                .lilyGlassButton()
                .accessibilityIdentifier(AccessibilityIdentifiers.tournamentLeave)
        case .full:
            AsyncButton(Copy.full)
                .lilyProminentButton()
                .accessibilityIdentifier(AccessibilityIdentifiers.tournamentJoin)
        }
    }

    /// Where the bracket and matches will be while the fetch is out: the room kept for them, or Try again fading
    /// into it once the fetch failed, in the shared slot so the content below keeps its place.
    @ViewBuilder var loadingSlot: some View {
        TournamentSegmentSlot {
            TournamentPreviewRoom(loadFailed: viewModel.previewLoadFailed, onRetry: retryLoad)
        }
        // A container's identifier would otherwise stamp every child; Try again keeps its own element.
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.tournamentLoading)
    }

    /// The bracket's columns start where the readable column does: the detail's margin on a phone, further in on a
    /// wide screen.
    private var bracketInset: CGFloat {
        let margin = DesignTokens.Layout.detailMargin
        return max(margin, (contentWidth - DesignTokens.Layout.readableWidth) / 2 + margin)
    }

    func sectionPicker(_ tournament: Tournament) -> some View {
        Picker(Copy.tournament, selection: $section) {
            ForEach(TournamentDetailSection.allCases, id: \.self) { Text($0.title(for: tournament)).tag($0) }
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier(AccessibilityIdentifiers.tournamentSection)
    }

    @ViewBuilder func segment(_ detail: TournamentDetail) -> some View {
        switch section {
        case .results where detail.tournament.format.drawsBracket && !detail.matches.isEmpty:
            // `BracketView` undoes the margin itself and scrolls edge to edge; only its inset follows the column.
            results(detail).padding(.horizontal, DesignTokens.Layout.detailMargin)
        case .results, .matches:
            results(detail).inReadableColumn()
        }
    }

    private func results(_ detail: TournamentDetail) -> some View {
        TournamentResultsSegment(showsMatches: section == .matches,
                                 detail: detail,
                                 onSelect: { presentedSheet = .match(id: $0.id) },
                                 bracketInset: bracketInset)
    }
}
