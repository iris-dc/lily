import SwiftUI

/// One event in the map's panel: who, when, where and how full at rest, with the join, the way there and the invite
/// under them; pulled up, what the host wrote and the way to the event's own page. The join and the leave are the
/// detail's own (`EventDetailViewModel`), so the rules, the refusals and the list behind stay the same.
struct EventMapPanelPage: View {
    /// What the page takes from the panel and the map around it.
    struct Chrome {
        let host: EventsMapHost
        let onDismiss: () -> Void
        /// The steps between the events of the spot; `nil` for a spot with one.
        let pager: MapPanelPager?
    }

    /// The list's copy of the event; the view model's is the one drawn, since it takes a join's answer first.
    let event: SportEvent
    let distance: String?
    @Binding var isExpanded: Bool
    let chrome: Chrome
    @State private var viewModel: EventDetailViewModel
    @Environment(\.motion) private var motion

    init(event: SportEvent, listing: EventListViewModel, isExpanded: Binding<Bool>, chrome: Chrome) {
        self.event = event
        distance = listing.distanceText(for: event)
        _isExpanded = isExpanded
        self.chrome = chrome
        _viewModel = State(initialValue: chrome.host.dependencies.makeEventDetailViewModel(for: event,
                                                                                           onChange: listing.replace))
    }

    private var shown: SportEvent { viewModel.event }

    var body: some View {
        PullUpPanel(isExpanded: $isExpanded, onDismiss: chrome.onDismiss) {
            summary
        } details: {
            details
        } actions: {
            actions
        }
        // A join on the event's own page, or a reload, reaches the list first.
        .onChange(of: event) { _, listed in viewModel.show(listed) }
    }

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
                    MapPanelFact(symbolName: DesignTokens.Symbols.time,
                                 text: shown.startsAt.formatted(LilyTheme.DateStyles.dateTime),
                                 detail: startsIn)
                    MapPanelFact(symbolName: DesignTokens.Symbols.location, text: shown.locationName, detail: distance)
                    spots
                }
            }
            .pullUpPanelTap(isExpanded: $isExpanded)
        }
    }

    /// The host as every screen names them: a deleted account by its placeholder.
    private var hostName: String { Tombstone.displayName(shown.hostName, deleted: shown.deleted) }

    /// The group and the host when the game is a group's, the host alone otherwise.
    private var subtitle: String {
        guard let group = shown.group?.name else { return AppBranding.People.hostedBy(name: hostName) }
        return AppBranding.Groups.caption([group, hostName])
    }

    private var startsIn: String {
        shown.startsAt.formatted(.relative(presentation: .named, unitsStyle: .abbreviated).locale(AppLocale.locale))
    }

    /// The spots with the price and the level beside them, or under them where one line cannot hold both.
    private var spots: some View {
        ViewThatFits(in: .horizontal) {
            MapPanelFactRow(symbolName: DesignTokens.Symbols.lookingFor) {
                availability
                Spacer(minLength: DesignTokens.Spacing.sm)
                chips
            }
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                MapPanelFactRow(symbolName: DesignTokens.Symbols.lookingFor) {
                    availability
                    Spacer(minLength: 0)
                }
                if hasChips {
                    MapPanelFactRow(symbolName: DesignTokens.Symbols.level) {
                        chips
                        Spacer(minLength: 0)
                    }
                }
            }
        }
    }

    @ViewBuilder private var availability: some View {
        if shown.playerLimit.hasCapacity {
            CapacityMeter(event: shown)
                .frame(width: DesignTokens.Layout.mapPanelMeterWidth)
        }
        Text(shown.availabilityText)
            .foregroundStyle(Color.lilyInk)
            .lineLimit(1)
            .fixedSize()
    }

    private var hasChips: Bool { !shown.isFree || shown.skillLevel != nil }

    @ViewBuilder private var chips: some View {
        if !shown.isFree {
            MapPanelChip(text: shown.priceText)
        }
        if let level = shown.skillLevel {
            MapPanelChip(text: level.displayName)
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            Divider()
                .overlay(Color.lilyInk.opacity(DesignTokens.Opacity.mapPanelRule))
            if let description = shown.description?.nonBlankTrimmed {
                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(Color.lilyInk)
                    .lineLimit(DesignTokens.Layout.mapPanelDescriptionLines)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let wish = shown.lookingFor?.nonBlankTrimmed {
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
            pageLink
        }
        .pullUpPanelTap(isExpanded: $isExpanded)
    }

    /// The way to everything the panel leaves out: who is in, the chat, the host's tools.
    private var pageLink: some View {
        NavigationLink(value: shown) {
            HStack(spacing: DesignTokens.Spacing.sm) {
                AvatarCircle(initials: hostName.initials, size: DesignTokens.Layout.avatarSmall)
                Text(AppBranding.People.hostedBy(name: hostName))
                    .foregroundStyle(Color.lilyInk)
                    .lineLimit(1)
                Spacer(minLength: DesignTokens.Spacing.sm)
                Text(AppBranding.Events.eventPage)
                    .foregroundStyle(.secondary)
                    .fixedSize()
                Image(systemName: DesignTokens.Symbols.chevron)
                    .foregroundStyle(Color.lilyAccent)
            }
            .font(LilyTheme.Fonts.caption)
            .frame(minHeight: DesignTokens.Layout.controlHeight)
            .contentShape(.rect)
        }
        .buttonStyle(PressFeedbackButtonStyle(motion: motion))
        .accessibilityIdentifier(AccessibilityIdentifiers.mapPanelPage)
    }

    private var actions: some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            primary
                .accessibilityIdentifier(AccessibilityIdentifiers.mapPanelPrimary)
            Button(action: shown.location.openInMaps) {
                Image(systemName: DesignTokens.Symbols.directions)
            }
            .lilyGlassIconButton()
            .accessibilityLabel(AppBranding.Events.openInMaps)
            .accessibilityIdentifier(AccessibilityIdentifiers.mapPanelDirections)
            if viewModel.permissions.canInvite {
                Button {
                    chrome.host.present(.inviteToEvent(shown.id))
                } label: {
                    Image(systemName: DesignTokens.Symbols.invite)
                }
                .lilyGlassIconButton()
                .accessibilityLabel(AppBranding.Groups.invite)
                .accessibilityIdentifier(AccessibilityIdentifiers.mapPanelInvite)
            }
        }
    }

    @ViewBuilder private var primary: some View {
        switch viewModel.panelAction {
        case .join:
            AsyncButton(AppBranding.joinAction) { await viewModel.join() }
                .lilyProminentButton()
        case .signIn:
            Button(AppBranding.joinAction) { chrome.host.present(.signIn) }
                .lilyProminentButton()
        case .leave:
            AsyncButton(AppBranding.leaveAction) { await viewModel.leave() }
                .lilyGlassButton()
        case .full:
            AsyncButton(AppBranding.eventFullAction)
                .lilyProminentButton()
        case .hosting:
            Text(AppBranding.hostingNotice)
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        case .none:
            Spacer(minLength: 0)
        }
    }
}
