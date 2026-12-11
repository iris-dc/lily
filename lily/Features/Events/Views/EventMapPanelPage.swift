import SwiftUI

/// One event in the map's panel: who, when, where and how full at rest, with the way to the event's own page, the
/// join, the way there and the invite under them; pulled up, what the host wrote. The join and the leave are the
/// detail's own (`EventDetailViewModel`), so the rules, the refusals and the list behind stay the same, and what
/// they change morphs in place as on the event's page.
struct EventMapPanelPage: View {
    /// The list's copy of the event; the view model's is the one drawn, since it takes a join's answer first.
    let event: SportEvent
    let distance: String?
    @Binding var isExpanded: Bool
    let chrome: MapPanelChrome
    @State private var viewModel: EventDetailViewModel

    init(event: SportEvent, listing: EventListViewModel, isExpanded: Binding<Bool>, chrome: MapPanelChrome) {
        self.event = event
        distance = listing.distanceText(for: event)
        _isExpanded = isExpanded
        self.chrome = chrome
        _viewModel = State(initialValue: chrome.host.dependencies.makeEventDetailViewModel(for: event,
                                                                                           onChange: listing.replace))
    }

    private var shown: SportEvent { viewModel.event }

    var body: some View {
        PullUpPanel(isExpanded: $isExpanded, hasDetails: hasDetails, onDismiss: chrome.onDismiss, axisLock: chrome.axisLock) {
            summary
        } details: {
            details
        } actions: {
            actions
        }
        .detailMorph(on: MapPanelMorphKey(subject: shown, action: viewModel.panelAction.drawn, canInvite: canInvite))
        // A join on the event's own page, or a reload, reaches the list first.
        .onChange(of: event) { _, listed in viewModel.show(listed) }
    }

    private var canInvite: Bool { viewModel.permissions.canInvite }

    private var wish: String? { shown.lookingFor?.nonBlankTrimmed }

    private var hasDetails: Bool { shown.description?.nonBlankTrimmed != nil || wish != nil }

    private var summary: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            if let pager = chrome.pager {
                pager
            }
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                MapPanelHeader(symbolName: shown.type.symbolName,
                               title: shown.title,
                               subtitle: subtitle,
                               onClose: chrome.onDismiss)
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                    MapPanelStartFact(startsAt: shown.startsAt)
                    MapPanelFact(symbolName: DesignTokens.Symbols.location, text: shown.locationName, detail: distance)
                    spots
                }
            }
            .pullUpPanelTap(isExpanded: $isExpanded, isEnabled: hasDetails)
        }
    }

    /// The host as every screen names them: a deleted account by its placeholder.
    private var hostName: String { Tombstone.displayName(shown.hostName, deleted: shown.deleted) }

    /// The group and the host when the game is a group's, the host alone otherwise.
    private var subtitle: String {
        guard let group = shown.group?.name else { return AppBranding.People.hostedBy(name: hostName) }
        return AppBranding.Groups.caption([group, hostName])
    }

    /// The spots, with the price and the level as chips.
    private var spots: some View {
        MapPanelFillRow(meter: shown.playerLimit.hasCapacity ? CapacityMeter(event: shown) : nil,
                        text: shown.availabilityText,
                        hasChips: !shown.isFree || shown.skillLevel != nil,
                        chipsSymbolName: DesignTokens.Symbols.level) {
            if !shown.isFree {
                MapPanelChip(text: shown.priceText)
            }
            if let level = shown.skillLevel {
                MapPanelChip(text: level.displayName)
            }
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            MapPanelDescription(text: shown.description)
            if let wish {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                    Text(AppBranding.Events.lookingForTitle)
                        .foregroundStyle(.secondary)
                    Text(wish)
                        .foregroundStyle(Color.lilyInk)
                        .lineLimit(DesignTokens.Layout.mapPanelWishLines)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .font(LilyTheme.Fonts.caption)
                .accessibilityElement(children: .combine)
            }
        }
        .pullUpPanelTap(isExpanded: $isExpanded)
    }

    /// The page is the way to everything the panel leaves out: who is in, the chat, the host's tools.
    private var actions: some View {
        MapPanelFoot(page: shown,
                     pageTitle: AppBranding.Events.eventPage,
                     action: viewModel.panelAction.drawn,
                     location: shown.location,
                     onInvite: canInvite ? { chrome.host.present(.inviteToEvent(shown.id)) } : nil) {
            primary
        }
    }

    @ViewBuilder private var primary: some View {
        switch viewModel.panelAction {
        case .join, .signIn:
            // One control for a guest and a member, so signing in swaps nothing.
            AsyncButton(AppBranding.joinAction) {
                if viewModel.panelAction == .signIn { chrome.host.present(.signIn) } else { await viewModel.join() }
            }
            .lilyProminentButton()
        case .leave:
            AsyncButton(AppBranding.leaveAction) { await viewModel.leave() }
                .lilyGlassButton()
        case .full:
            AsyncButton(AppBranding.eventFullAction)
                .lilyProminentButton()
        case .hosting:
            MapPanelNotice(text: AppBranding.hostingNotice)
        case .none:
            Spacer(minLength: 0)
        }
    }
}
