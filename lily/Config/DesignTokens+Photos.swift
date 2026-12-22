import CoreGraphics

nonisolated extension DesignTokens.Layout {
    /// The caller's photo on its own page.
    static let photoPageAvatar: CGFloat = 200
    /// The camera mark on the profile's circle, and the ring that sets it off the circle.
    static let photoBadge: CGFloat = 28
    static let photoBadgeRing: CGFloat = 2
    /// A line that fills as an upload goes: its height, and its width under the caller's photo.
    static let progressLineHeight: CGFloat = 4
    static let photoProgressWidth: CGFloat = 160
    /// The ring round the opening a profile photo is framed in.
    static let hairline: CGFloat = 1
    /// A coach's photos: the gap between tiles, a tile's corner, the side of a square in the page's strip, the
    /// columns of the page that manages them, and how far the page's cover reaches down before it has faded out.
    static let photoTileGap: CGFloat = 8
    static let photoTileCorner: CGFloat = 14
    static let coachStripTile: CGFloat = 76
    /// About the side a tile of the three columns has, which its decode is sized to; and a free place's dashes.
    static let coachPhotoTileSide: CGFloat = 130
    static let placeDash: [CGFloat] = [5, 4]
    static let coachPhotoColumns = 3
    /// How much a tile grows while it is carried to another place.
    static let liftedTileScale: CGFloat = 1.06
    static let coachCoverHeight: CGFloat = 260
    /// How far below the bar the shade at the cover's top reaches, so the bar reads over any photo.
    static let coachCoverScrim: CGFloat = 48
    /// How far the circle on a coach's page sits over the cover's lower edge.
    static let coachCoverOverlap: CGFloat = 56
    /// The ring that sets the circle off the cover behind it.
    static let coachCoverRing: CGFloat = 4
    /// The page dots under a photo opened full screen, and the box each of its bar's glyphs is drawn in.
    static let viewerDot: CGFloat = 6
    static let viewerGlyphBox: CGFloat = 20
    /// How far down a coach's page the name under the cover ends: scrolled past it, the bar takes the title.
    static let coachCoverNameDepth: CGFloat = 350
}

nonisolated extension DesignTokens.Opacity {
    /// What is shaded round the opening while a photo is framed, and the opening's ring.
    static let cropShade: Double = 0.72
    static let cropRing: Double = 0.85
    /// The track a progress line fills.
    static let progressTrack: Double = 0.14
    /// A tile whose photo is still uploading, and an empty place's dashes.
    static let uploadingTile: Double = 0.45
    static let emptyPlace: Double = 0.22
    /// Where a coach's cover has faded out, as a share of its height from the top.
    static let coverFadeStart: Double = 0.38
    /// The shade at the top of a coach's cover, under the bar and the status bar.
    static let coverScrim: Double = 0.7
    /// How much of the glow's maroon the camera mark's ring takes, so it reads as cut out of the page behind the
    /// top of the profile and not as an outline.
    static let badgeRingGlow: Double = 0.45
    /// The light rim that sets a photo's circle off what is behind it, as glass's edge does for initials.
    static let photoRim: Double = 0.2
    /// A page dot that is not the one shown.
    static let viewerDotIdle: Double = 0.35
}

nonisolated extension DesignTokens.Symbols {
    static let photoBadge = "camera.fill"
    static let addPhoto = "plus"
    static let makeCover = "star"
    static let removePhoto = "trash"
    static let retryUpload = "arrow.clockwise"
    static let closeViewer = "xmark"
    static let viewerMore = "ellipsis"
}
