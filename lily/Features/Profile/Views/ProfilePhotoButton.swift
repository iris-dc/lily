import SwiftUI

/// The circle at the top of the caller's own profile: their photo, or their initials (a glyph while the name is
/// unknown), with the member's ring. While the backend takes photos it carries a camera mark and opens the photo's
/// page; otherwise it is the plain circle.
struct ProfilePhotoButton: View {
    let displayName: String?
    let photo: RemotePhoto?
    let isMember: Bool
    /// Whether a photo can be set at all.
    let isOffered: Bool
    let action: () -> Void

    var body: some View {
        if isOffered {
            Button(action: action) { circle.overlay(alignment: .bottomTrailing) { badge } }
                .buttonStyle(.plain)
                .accessibilityLabel(photo == nil ? AppBranding.Photos.addYours : AppBranding.Photos.changeYours)
                .accessibilityIdentifier(AccessibilityIdentifiers.profilePhoto)
        } else {
            circle
        }
    }

    private var circle: some View {
        AvatarCircle(initials: displayName?.initials ?? "",
                     systemImage: displayName == nil ? DesignTokens.Symbols.profile : nil,
                     photo: photo)
            .premiumRing(isMember)
    }

    /// A mark, so the accent may fill it; the ring in the page's colour sets it off the circle.
    private var badge: some View {
        Image(systemName: DesignTokens.Symbols.photoBadge)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white)
            .frame(width: DesignTokens.Layout.photoBadge, height: DesignTokens.Layout.photoBadge)
            .background(Color.lilyAccent, in: .circle)
            .overlay {
                Circle().strokeBorder(Color.lilySurface.mix(with: .lilyAccentDeep, by: DesignTokens.Opacity.badgeRingGlow),
                                      lineWidth: DesignTokens.Layout.photoBadgeRing)
            }
            .accessibilityHidden(true)
    }
}
