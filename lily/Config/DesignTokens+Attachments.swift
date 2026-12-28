import QuartzCore
import SwiftUI
import UniformTypeIdentifiers

nonisolated extension DesignTokens.Symbols {
    /// The attach menu's "+", its items, and the glyphs of the media kinds.
    static let attach = "plus.circle"
    static let photoLibrary = "photo.on.rectangle"
    static let camera = "camera"
    /// Where the camera would be for someone who refused it.
    static let cameraRefused = "camera.badge.ellipsis"
    static let file = "doc"
    static let play = "play.fill"
    /// A video tile whose thumbnail could not be loaded.
    static let videoPlaceholder = "film"
    /// The X on a picked picture in the strip.
    static let remove = "xmark.circle.fill"
    static let stopUpload = "stop.circle"
    /// Sharing the full picture from the viewer.
    static let share = "square.and.arrow.up"
    /// On a file card whose bytes are not on the device yet.
    static let download = "arrow.down.circle"
    /// The glyph of a file card by what the file conforms to, first match wins; `file` for everything else.
    static let fileGlyphs: [(type: UTType, symbol: String)] = [
        (.pdf, "doc.richtext"),
        (.archive, "doc.zipper"),
        (.spreadsheet, "tablecells"),
        (.presentation, "rectangle.on.rectangle"),
        (.audio, "waveform"),
        (.movie, "film"),
        (.image, "photo"),
        (.text, "doc.text"),
    ]
}

nonisolated extension DesignTokens.Layout {
    /// Side of a picked picture's tile in the strip above the composer.
    static let attachmentThumb: CGFloat = 72
    /// Gap between the tiles of a gallery in a bubble.
    static let gallerySpacing: CGFloat = 2
    /// The accent frame around a message's pictures and videos, which also fills the gaps between its tiles.
    static let galleryOutlineWidth: CGFloat = 3
    /// The corners of a tile that meet another tile; the gallery's own corners follow its frame.
    static let galleryInnerCornerRadius: CGFloat = 4
    /// A single picture in a bubble is never taller than this; a tall one gets narrower instead.
    static let galleryMaxHeight: CGFloat = 320
    /// Width of a gallery as a share of the list: with the bubble's padding and another sender's avatar column it
    /// stays inside `bubbleMaxWidthFraction` on every iPhone width.
    static let galleryWidthFraction: CGFloat = 0.6
    /// Stroke of the upload progress ring on a strip tile.
    static let progressRingWidth: CGFloat = 3
    /// Diameter of the progress ring and of the X on a strip tile.
    static let stripBadgeSize: CGFloat = 22
    /// How far a picture in the viewer may be zoomed in.
    static let viewerMaxZoom: CGFloat = 4
    /// The scale under which a photo let go of counts as not magnified and goes back to its own size.
    static let viewerZoomRest: CGFloat = 1.1
    /// How far up or down the viewer is dragged, the throw included, before letting go closes it.
    static let viewerDismissDistance: CGFloat = 140
    /// How far up or down the dragged picture has gone when the black behind it has faded out, showing the chat.
    static let viewerFadeDistance: CGFloat = 280
    /// How far back toward its tile (the viewer's progress) the moving picture's top is cut to the chat's rows' area: by
    /// then the chat shows through the backdrop, and a tile's part under a bar shows its own picture there.
    static let viewerViewportCutProgress: CGFloat = 0.5
    /// The play badge over a video tile in a bubble, and its smaller sibling on a strip tile.
    static let playBadgeSize: CGFloat = 44
    static let stripPlayBadgeSize: CGFloat = 24
    /// The play glyph's point size as a share of its badge.
    static let playGlyphFraction: CGFloat = 0.45
    /// The ring the player and a file card fill while the bytes download.
    static let downloadRingSize: CGFloat = 44
    /// A picked file's chip in the strip is this wide (as tall as the picture tiles beside it).
    static let fileChipWidth: CGFloat = 168
    /// The type glyph's square on a file card, and how many lines the name may take.
    static let fileIconSize: CGFloat = 40
    static let fileNameLines = 2
}

nonisolated extension DesignTokens.Opacity {
    /// The scrim over the last tile of a gallery that hides more pictures, under the "+N".
    static let galleryOverflowScrim: Double = 0.45
    /// The glyph on a tile whose picture could not be loaded.
    static let attachmentPlaceholderGlyph: Double = 0.35
    /// The dark circle behind the strip's X, so it reads on any picture.
    static let stripBadgeBacking: Double = 0.6
    /// The dark circle behind a play badge and the dark capsule behind a video's duration.
    static let playBadgeBacking: Double = 0.55
    /// The size caption under a file's name, quieter than the name.
    static let fileCaption: Double = 0.75
}

nonisolated extension DesignTokens.Duration {
    /// How long the viewer takes to open out of a tile, to land back on it and to spring back from a short drag.
    static let viewerTransition: TimeInterval = 0.28
    /// The viewer's moves run at the display's fastest rate, 120 Hz where it has one and 60 elsewhere.
    static let viewerFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
    /// The curve of a move from rest (the open, a close by the button): a critically damped spring's shape, as the
    /// system's own moves, but over an exact time, so a move hands over the moment it ends (a spring's completion came
    /// about a second after it looked done). It starts gently, so no frame jumps far: at most a seventh of the way.
    static let viewerTransitionCurve = UnitCurve.bezier(startControlPoint: UnitPoint(x: 0.2, y: 0.05),
                                                        endControlPoint: UnitPoint(x: 0.2, y: 1))
    /// The curve of a move out of a drag (a throw that closes, the spring back from a short one): quick out of the
    /// start, carrying on at the finger's speed, and a long gentle stop.
    static let viewerThrowCurve = UnitCurve.bezier(startControlPoint: UnitPoint(x: 0.2, y: 0.8),
                                                   endControlPoint: UnitPoint(x: 0.2, y: 1))
    /// The full picture fading in over the thumbnail when it lands in an open viewer.
    static let viewerSharpen: TimeInterval = 0.25
    /// How long a throw in the viewer is projected forward at the speed it was let go with, to count it in the distance.
    static let viewerThrowProjection: TimeInterval = 0.15
}
