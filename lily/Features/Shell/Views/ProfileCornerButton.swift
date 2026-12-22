import SwiftUI

/// The top-left corner control of every tab root: the caller's initials circle when signed in, the person glyph for a
/// guest or a fresh sign-in whose first profile load has not named the caller yet — the same `AvatarCircle` fallback
/// the profile header draws. The initials come from the profile snapshot, there at first frame with no network; the
/// lazy load-on-profile-open rule is untouched, since the sheet's content runs it. Tapping it presents the profile
/// sheet (`AppNavigation.isProfilePresented`, mounted by `MainTabView`). An iOS 26 toolbar item draws its own glass
/// capsule, so the item hides it and the circle's glass is the one surface — no glass on glass; the circle backs out
/// of the hidden capsule's content inset to take the capsule's own leading edge, flush with the large titles.
struct ProfileCornerButton: ToolbarContent {
    let dependencies: AppDependencies

    /// The signed-in caller's initials, or `nil` when the glyph must stand in (a guest, or no known name yet).
    private var initials: String? {
        guard dependencies.sessionController.state.isSignedIn else { return nil }
        guard let initials = dependencies.profile.displayName?.initials, !initials.isEmpty else { return nil }
        return initials
    }

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button {
                dependencies.navigation.isProfilePresented = true
            } label: {
                AvatarCircle(initials: initials ?? "",
                             systemImage: initials == nil ? DesignTokens.Symbols.profile : nil,
                             size: DesignTokens.Layout.profileCornerSize,
                             photo: dependencies.sessionController.state.isSignedIn ? dependencies.profile.avatar : nil)
                    // A plain button is as large as its label: the circle stands in a finger's worth of room.
                    .frame(width: DesignTokens.Layout.controlHeight, height: DesignTokens.Layout.controlHeight)
                    .contentShape(.rect)
            }
            // A plain button is always the bar's custom view: a bar button of the system's own is laid out by what
            // its label holds, and stood 10 pt further in once the label held a photo.
            .buttonStyle(.plain)
            // The hidden capsule keeps its content inset, which held the circle off the large titles' leading margin.
            .padding(.leading, -DesignTokens.Layout.profileCornerCapsuleInset)
            .accessibilityLabel(AppBranding.profileTitle)
            .accessibilityIdentifier(AccessibilityIdentifiers.profileCorner)
        }
        .sharedBackgroundVisibility(.hidden)
    }
}
