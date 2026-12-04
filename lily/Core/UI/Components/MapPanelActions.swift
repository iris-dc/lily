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
        }
    }
}
