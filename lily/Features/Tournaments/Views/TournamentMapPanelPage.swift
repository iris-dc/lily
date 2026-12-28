import SwiftUI

/// One tournament in the map's panel: who organises it, when, where and how many entries are in at rest, with the
/// way to the tournament's own page, the join, the way there and the invite under them; pulled up, what the
/// organiser wrote and when registration closes. An individual's join is the detail's own (`TournamentDetailViewModel`);
/// a team is entered on the page, where its name is asked for, and so is a leave, where it is confirmed.
struct TournamentMapPanelPage: View {
    /// The list's copy; the view model's is the one drawn, since it takes a join's answer first.
    let tournament: Tournament
    let distance: String?
    @Binding var isExpanded: Bool
    let chrome: MapPanelChrome
    @State private var viewModel: TournamentDetailViewModel

    init(tournament: Tournament, listing: TournamentListViewModel, isExpanded: Binding<Bool>, chrome: MapPanelChrome) {
        self.tournament = tournament
        distance = listing.distanceText(for: tournament)
        _isExpanded = isExpanded
        self.chrome = chrome
        _viewModel = State(initialValue: chrome.host.dependencies.makeTournamentDetailViewModel(
            for: tournament.destination,
            onChange: listing.replace))
    }

    private typealias Copy = AppBranding.Tournaments

    private var shown: Tournament { viewModel.tournament ?? tournament }

    /// The organiser as every screen names them: a deleted account by its placeholder.
    private var organiser: String { Tombstone.displayName(shown.organizerName, deleted: shown.deleted) }

    var body: some View {
        PullUpPanel(isExpanded: $isExpanded, hasDetails: hasDetails, onDismiss: chrome.onDismiss, axisLock: chrome.axisLock) {
            summary
        } details: {
            details
        } actions: {
            actions
        }
        .detailMorph(on: MapPanelMorphKey(subject: shown, action: viewModel.panelAction.drawn, canInvite: canInvite))
        // An entry made on the tournament's own page, or a reload, reaches the list first.
        .onChange(of: tournament) { _, listed in viewModel.show(listed) }
    }

    private var canInvite: Bool { viewModel.permissions.canInvite }

    private var hasDetails: Bool {
        shown.description?.nonBlankTrimmed != nil || shown.registrationClosesAt != nil
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            if let pager = chrome.pager {
                pager
            }
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                MapPanelHeader(symbolName: shown.type.symbolName,
                               title: shown.name,
                               subtitle: subtitle,
                               onClose: chrome.onDismiss)
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                    MapPanelStartFact(startsAt: shown.startsAt)
                    MapPanelFact(symbolName: DesignTokens.Symbols.location, text: shown.locationName, detail: distance)
                    entries
                }
            }
            .pullUpPanelTap(isExpanded: $isExpanded, isEnabled: hasDetails)
        }
    }

    /// The group and the organiser when the tournament is a group's, the organiser alone otherwise.
    private var subtitle: String {
        guard let group = shown.group?.name else { return AppBranding.People.organisedBy(name: organiser) }
        return AppBranding.Groups.caption([group, organiser])
    }

    /// The entries, with the format and a team's size as chips.
    private var entries: some View {
        MapPanelFillRow(meter: CapacityMeter(fillRatio: shown.fillRatio, isFull: shown.isFull, isNearlyFull: shown.isNearlyFull),
                        text: shown.entriesText,
                        hasChips: true,
                        chipsSymbolName: DesignTokens.Symbols.tournament) {
            MapPanelChip(text: shown.format.displayName)
            if shown.isTeam {
                MapPanelChip(text: Copy.Create.teamSize(shown.teamSize))
            }
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            MapPanelDescription(text: shown.description)
            if let closes = shown.registrationClosesAt {
                MapPanelFact(symbolName: DesignTokens.Symbols.time,
                             text: shown.deadlineCaption(now: .now),
                             detail: closes.formatted(LilyTheme.DateStyles.dateTime))
            }
        }
        .pullUpPanelTap(isExpanded: $isExpanded)
    }

    private var actions: some View {
        MapPanelFoot(page: shown.destination,
                     pageTitle: AppBranding.Events.tournamentPage,
                     action: viewModel.panelAction.drawn,
                     location: shown.location,
                     onInvite: canInvite ? { chrome.host.present(.inviteToTournament(shown.id)) } : nil) {
            primary
        }
    }

    @ViewBuilder private var primary: some View {
        switch viewModel.panelAction {
        case .join, .signIn:
            // One control for a guest and an entrant-to-be, so signing in swaps nothing.
            AsyncButton(Copy.join) {
                if viewModel.panelAction == .signIn { chrome.host.present(.signIn) } else { await viewModel.join() }
            }
            .lilyProminentButton()
        case .team:
            NavigationLink(value: shown.destination) {
                Text(Copy.joinWithTeam)
            }
            .lilyProminentButton()
        case .full:
            AsyncButton(Copy.full)
                .lilyProminentButton()
        case .entered:
            MapPanelNotice(text: Copy.enteredNotice)
        case .closed:
            MapPanelNotice(text: Copy.registrationClosed)
        case .none:
            Spacer(minLength: 0)
        }
    }
}
