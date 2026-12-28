import SwiftUI

/// Initials (or a glyph) in a tinted circle: the profile's avatar, a group's mark in its row, a member's in the roster,
/// a game's or a tournament's sport. A person who has a photo is drawn with it over the initials, which stay
/// until it arrives and when it cannot be had. The diameter comes from `DesignTokens.Layout.avatarSmall` / `avatarMedium` /
/// `avatarSize`; a glyph takes the tint's font and colour.
///
/// The tint is a meaning: accent for a person (profiles, rosters, invitees), secondary for a mark (groups, the inbox's
/// cards) and for another sender's avatar in a room, sport for an event's or a tournament's type. Every amber mark sits
/// at `DesignTokens.Opacity.secondaryGlassTint`. A sport mark is the plain maroon-to-accent fill with a white glyph
/// (`sportFill(in:)`), not glass: a fill is a mark the accent may colour, and amber read as foreign beside the red.
struct AvatarCircle: View {
    /// What the circle stands for; the surface and its strength follow.
    enum Tint {
        case accent
        case secondary
        case sport
    }

    let initials: String
    /// Drawn instead of the initials when given (a group's event type).
    var systemImage: String?
    var size: CGFloat = DesignTokens.Layout.avatarSize
    var tint: Tint = .accent
    /// The person's photo, drawn over the initials once the loader has it.
    var photo: RemotePhoto?
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        Group {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(glyphFont)
                    .foregroundStyle(tint == .sport ? Color.white : Color.primary)
            } else {
                Text(initials)
                    .font(LilyTheme.Fonts.avatarInitials(size: size))
            }
        }
        .frame(width: size, height: size)
        .modifier(AvatarSurface(tint: tint))
        .overlay {
            if let photo {
                // A photo covers the glass and its edge: its rim parts it from a neighbour in a stack.
                RemotePhotoView(photo: photo, variant: photoVariant, side: size, rimmed: true)
                    .clipShape(.circle)
            }
        }
        .accessibilityHidden(true)
    }

    /// The small copy wherever it has the pixels the circle shows; the photo itself for a larger circle.
    private var photoVariant: RemotePhoto.Variant {
        size * displayScale > CGFloat(AppConfig.Media.avatarThumbnailDimension) ? .full : .thumb
    }

    private var glyphFont: Font {
        tint == .sport ? LilyTheme.Fonts.sportGlyph(size: size) : LilyTheme.Fonts.avatarInitials(size: size)
    }
}

/// The circle under the glyph or the initials: tinted glass, or the sport fill.
private struct AvatarSurface: ViewModifier {
    let tint: AvatarCircle.Tint

    func body(content: Content) -> some View {
        switch tint {
        case .accent:
            content.lilyGlass(LilyTheme.tintedGlass(Color.lilyAccent.opacity(DesignTokens.Opacity.glassTint)), in: .circle)
        case .secondary:
            content.lilyGlass(LilyTheme.tintedGlass(Color.lilySecondary.opacity(DesignTokens.Opacity.secondaryGlassTint)),
                              in: .circle)
        case .sport:
            content.sportFill(in: .circle)
        }
    }
}

extension AvatarCircle {
    /// A glyph alone, for a mark with no name to take initials from. In an extension so the memberwise initializer
    /// survives.
    init(systemImage: String,
         size: CGFloat = DesignTokens.Layout.avatarSize,
         tint: Tint = .accent) {
        self.init(initials: "", systemImage: systemImage, size: size, tint: tint)
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        VStack(spacing: DesignTokens.Spacing.lg) {
            AvatarCircle(initials: "AT")
            AvatarCircle(initials: "KK", size: DesignTokens.Layout.avatarMedium, tint: .secondary)
            AvatarCircle(systemImage: EventType.running.symbolName, size: DesignTokens.Layout.avatarMedium, tint: .sport)
        }
    }
}
#endif
