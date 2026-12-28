import SwiftUI

/// What stands where content has not arrived yet: nothing to see. The app never spins: a screen draws what it
/// already knows, and the rest fades in when it lands (`arrivalFade(on:)`). The space has a small footprint of
/// its own, so a caller's frame and padding give it room, and VoiceOver still hears that something is on its way.
struct LoadingSpace: View {
    var body: some View {
        Color.clear
            .frame(width: DesignTokens.Layout.loadingSpaceSize, height: DesignTokens.Layout.loadingSpaceSize)
            .accessibilityElement()
            .accessibilityLabel(AppBranding.loading)
            .accessibilityIdentifier(AccessibilityIdentifiers.loadingSpace)
    }
}

#if DEBUG
#Preview {
    ContentScreen { LoadingSpace() }
}
#endif
