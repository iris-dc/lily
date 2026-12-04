import SwiftUI

/// The start as a panel fact: the date and time in the app's one style, and how soon beside it.
struct MapPanelStartFact: View {
    let startsAt: Date

    var body: some View {
        MapPanelFact(symbolName: DesignTokens.Symbols.time,
                     text: startsAt.formatted(LilyTheme.DateStyles.dateTime),
                     detail: startsAt.formatted(.relative(presentation: .named, unitsStyle: .abbreviated)
                         .locale(AppLocale.locale)))
    }
}

/// What opens a pulled-up panel's details: the rule under the summary and, when something was written, the
/// description under it.
struct MapPanelDescription: View {
    let text: String?

    var body: some View {
        Divider()
            .overlay(Color.lilyInk.opacity(DesignTokens.Opacity.mapPanelRule))
        if let text = text?.nonBlankTrimmed {
            Text(text)
                .font(.subheadline)
                .foregroundStyle(Color.lilyInk)
                .lineLimit(DesignTokens.Layout.mapPanelDescriptionLines)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// A line in place of the panel's main control, where there is nothing to press: "You host this event", "You're in".
struct MapPanelNotice: View {
    let text: String

    var body: some View {
        Text(text)
            .font(LilyTheme.Fonts.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// What a join or a leave moves in a map panel: the count, the main control, the invite.
nonisolated struct MapPanelMorphKey<Subject: Equatable, Action: Equatable>: Equatable {
    let subject: Subject
    let action: Action
    let canInvite: Bool
}

/// The foot of a map panel: the way to the page over the row of the main control and the side actions. The main
/// control changes hands as a whole when what it offers changes (Join turning into Leave), under the animation of
/// the panel around it (`detailMorph`): the one leaving blurs out as the next blurs in, so two labels never read
/// side by side.
struct MapPanelFoot<Page: Hashable, Action: Hashable, Primary: View>: View {
    let page: Page
    let pageTitle: String
    /// What the main control draws (`drawn`), the identity it is replaced by.
    let action: Action
    let location: EventLocation
    /// `nil` for a caller who may not invite.
    let onInvite: (() -> Void)?
    @ViewBuilder let primary: () -> Primary

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            MapPanelPageLink(value: page, title: pageTitle)
            HStack(spacing: DesignTokens.Spacing.sm) {
                primary()
                    .accessibilityIdentifier(AccessibilityIdentifiers.mapPanelPrimary)
                    .id(action)
                    .transition(.blurReplace)
                MapPanelSideActions(location: location, onInvite: onInvite)
            }
        }
    }
}

/// The panel's two side actions: the way to the place in Maps, and the invite for a caller who may send one.
struct MapPanelSideActions: View {
    let location: EventLocation
    /// `nil` for a caller who may not invite.
    let onInvite: (() -> Void)?

    var body: some View {
        Button(action: location.openInMaps) {
            Image(systemName: DesignTokens.Symbols.directions)
        }
        .lilyGlassIconButton()
        .accessibilityLabel(AppBranding.Events.openInMaps)
        .accessibilityIdentifier(AccessibilityIdentifiers.mapPanelDirections)
        if let onInvite {
            Button(action: onInvite) {
                Image(systemName: DesignTokens.Symbols.invite)
            }
            .lilyGlassIconButton()
            .accessibilityLabel(AppBranding.Groups.invite)
            .accessibilityIdentifier(AccessibilityIdentifiers.mapPanelInvite)
            .detailBarIconTransition()
        }
    }
}
