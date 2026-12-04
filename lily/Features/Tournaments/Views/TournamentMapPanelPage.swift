import SwiftUI

/// One tournament in the map's panel: who organises it, when, where and how many entries are in at rest, with the
/// join, the way there and the invite under them; pulled up, what the organiser wrote, when registration closes
/// and the way to the tournament's own page. An individual's join is the detail's own (`TournamentDetailViewModel`);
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
        PullUpPanel(isExpanded: $isExpanded, onDismiss: chrome.onDismiss) {
            summary
        } details: {
            details
        } actions: {
            actions
        }
        // An entry made on the tournament's own page, or a reload, reaches the list first.
        .onChange(of: tournament) { _, listed in viewModel.show(listed) }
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
            .pullUpPanelTap(isExpanded: $isExpanded)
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
                             text: Copy.registrationCloses,
                             detail: closes.formatted(LilyTheme.DateStyles.dateTime))
            }
            MapPanelPageLink(value: shown.destination,
                             person: organiser,
                             caption: AppBranding.People.organisedBy(name: organiser),
                             title: AppBranding.Events.tournamentPage)
        }
        .pullUpPanelTap(isExpanded: $isExpanded)
    }

    private var actions: some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            primary
                .accessibilityIdentifier(AccessibilityIdentifiers.mapPanelPrimary)
            MapPanelSideActions(location: shown.location,
                                onInvite: viewModel.permissions.canInvite
                                    ? { chrome.host.present(.inviteToTournament(shown.id)) }
                                    : nil)
        }
    }

    @ViewBuilder private var primary: some View {
        switch viewModel.panelAction {
        case .join:
            AsyncButton(Copy.join) { await viewModel.join() }
                .lilyProminentButton()
        case .signIn:
            Button(Copy.join) { chrome.host.present(.signIn) }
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
