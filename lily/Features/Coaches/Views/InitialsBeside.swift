import SwiftUI

/// A person's initials, or their photo over them, beside the lines about them; over the lines at the accessibility
/// type sizes, where a column beside would leave the lines no width.
struct InitialsBeside<Lines: View>: View {
    /// The name the initials are taken from.
    let name: String
    /// Where the initials stand beside the lines: at their top, or centred on them.
    var alignment: VerticalAlignment = .top
    /// The circle's side.
    var size: CGFloat = DesignTokens.Layout.avatarMedium
    /// The person's photo, where the surface shows one.
    var photo: RemotePhoto?
    @ViewBuilder let lines: () -> Lines
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                avatar
                lines()
            }
        } else {
            HStack(alignment: alignment, spacing: DesignTokens.Spacing.md) {
                avatar
                lines()
            }
        }
    }

    private var avatar: some View {
        AvatarCircle(initials: name.initials, size: size, photo: photo)
    }
}
