import SwiftUI

/// A picture filling its tile, cropped to it, or its stand-in: the bare tile while it loads, a faint glyph when it
/// could not be loaded. What the wait ends in, the picture or the glyph, is drawn at once when the device held it and
/// fades in when it arrived (`fades`). Flexible, so the gallery or the strip sizes it; a plain fill, never glass, like
/// the bubble it sits in. Touches and VoiceOver stop at the tile too: `clipped()` crops only the drawing, so a
/// portrait picture filling the wide last tile of a gallery took the taps meant for the two tiles above it.
struct AttachmentTile: View {
    let image: UIImage?
    let isLoading: Bool
    /// Whether what the tile waits for arrives (fetched, or prepared while the tile stood) rather than being read
    /// from the device; the caller knows which, and says so before the wait ends.
    let fades: Bool
    /// The glyph shown when the picture could not be loaded; a video tile names its own.
    var placeholderSymbol = DesignTokens.Symbols.photoLibrary

    /// What the tile holds, never the picture itself: one picture taking another's place fades nothing.
    private enum Phase: Hashable {
        case waiting, picture, unavailable
    }

    var body: some View {
        Color.lilySurface
            .overlay {
                // The stack holds what comes and goes, so it carries the fade.
                ZStack {
                    if let image {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .transition(.opacity)
                    } else if isLoading {
                        LoadingSpace()
                    } else {
                        Image(systemName: placeholderSymbol)
                            .font(.title2)
                            .foregroundStyle(.secondary)
                            .opacity(DesignTokens.Opacity.attachmentPlaceholderGlyph)
                            .transition(.opacity)
                    }
                }
                // `nil` also takes away an animation the update came with, so what the device held is drawn at once.
                .animation(fades ? .arrival : nil, value: phase)
            }
            .clipped()
            .contentShape([.interaction, .accessibility], .rect)
    }

    private var phase: Phase {
        if image != nil { return .picture }
        return isLoading ? .waiting : .unavailable
    }
}

/// A picture from a file on the device (a picked draft's thumbnail, in the strip and in the unsent bubble), decoded
/// off the main actor at a tile's side whether the preparer left a thumbnail or only the picture; the bare tile while
/// the preparer still works on it. A file that was there when the tile first stood is drawn at once (the unsent
/// bubble); one the tile waited on the preparer for fades in (a just-picked item in the strip).
struct LocalImage: View {
    let url: URL
    let isPreparing: Bool
    @State private var image: UIImage?
    @State private var failed = false
    /// The tile stood while the preparer worked, so its picture is one that arrives.
    @State private var awaitedPreparer = false

    private struct LoadKey: Hashable {
        let url: URL
        let isPreparing: Bool
    }

    var body: some View {
        AttachmentTile(image: image, isLoading: isPreparing || (image == nil && !failed), fades: awaitedPreparer)
            .task(id: LoadKey(url: url, isPreparing: isPreparing)) {
                guard !isPreparing else {
                    awaitedPreparer = true
                    return
                }
                image = try? await ImageFile.load(url, maxDimension: AttachmentVariant.thumbnail.maxDecodedDimension)
                failed = image == nil
            }
    }
}
