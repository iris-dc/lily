import SwiftUI

/// One page of `AttachmentViewerSheet`: the full picture, decoded before the viewer opened or through the
/// `AttachmentLoader` here, over the thumbnail until it lands, when it fades in (the tile's thumbnail, or one loaded
/// here for a picture behind "+N" and handed up through `onPreview`), fitted to the whole screen; pinch to zoom up to
/// `viewerMaxZoom`, double-tap to reset. A page with neither yet is black, and its first picture fades in. `onLoaded`
/// hands the full picture up so the pager can offer it to Share, and `onZoomed` tells it whether the picture is zoomed
/// in or being pinched, when a drag does not close the viewer. No identifier of its own: the pager is the container
/// the UI tests find.
struct ImageViewerPage: View {
    let attachment: Attachment
    let message: ChatMessage
    let loader: AttachmentLoader
    /// The full picture, when the chat decoded it before the viewer opened.
    let preloaded: UIImage?
    /// The tile's thumbnail, when the chat had it on screen.
    let thumbnail: UIImage?
    let onPreview: (UIImage) -> Void
    let onLoaded: (UIImage) -> Void
    let onZoomed: (Bool) -> Void
    @State private var picture = AttachmentImageLoad()
    @State private var preview = AttachmentImageLoad()
    @State private var zoom: CGFloat = 1
    @State private var settledZoom: CGFloat = 1
    /// Whether a pinch is under way; back to false however it ends, a cancel included.
    @GestureState private var isPinching = false

    private typealias Copy = AppBranding.Chat.Attachments

    /// What the page holds, never the picture itself: the full picture sharpening over its stand-in is one phase.
    private enum Phase: Hashable {
        case waiting, picture, failed
    }

    var body: some View {
        content
            .arrivalFade(on: phase)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .task {
                if let preloaded {
                    onLoaded(preloaded)
                } else if let loaded = await picture.load(attachment, variant: .full, in: message, through: loader) {
                    onLoaded(loaded)
                }
            }
            .task {
                guard thumbnail == nil, preloaded == nil else { return }
                if let loaded = await preview.load(attachment, variant: .thumbnail, in: message, through: loader) {
                    onPreview(loaded)
                }
            }
            // From the first appearance, so a page the pager made again at full size clears what its last one reported.
            .onChange(of: isPinching || settledZoom > 1, initial: true) { _, isZoomed in onZoomed(isZoomed) }
            .onChange(of: isPinching) { _, pinching in
                if !pinching { settle(to: min(max(zoom, 1), DesignTokens.Layout.viewerMaxZoom)) }
            }
    }

    /// The full picture, once there is one.
    private var full: UIImage? { preloaded ?? picture.image }

    /// What stands in for it until then.
    private var standIn: UIImage? { thumbnail ?? preview.image }

    private var phase: Phase {
        if full != nil || standIn != nil { return .picture }
        return picture.failed ? .failed : .waiting
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .picture:
            ZStack {
                if let standIn, full == nil {
                    // Leaves only once the full picture has faded in over it.
                    fitted(standIn)
                        .transition(.asymmetric(insertion: .identity, removal: .opacity.animation(sharpened)))
                }
                if let full {
                    fitted(full)
                        .transition(.opacity)
                }
            }
            .animation(.easeOut(duration: DesignTokens.Duration.viewerSharpen), value: full != nil)
            .scaleEffect(zoom)
            .gesture(magnify)
            .onTapGesture(count: 2) { settle(to: 1) }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Copy.photo)
            .accessibilityAddTraits(.isImage)
        case .failed:
            Image(systemName: DesignTokens.Symbols.photoLibrary)
                .font(.largeTitle)
                .foregroundStyle(.secondary)
        case .waiting:
            LoadingSpace()
        }
    }

    /// The stand-in's going: after the full picture's fade, in no time.
    private var sharpened: Animation {
        .linear(duration: 0).delay(DesignTokens.Duration.viewerSharpen)
    }

    private func fitted(_ image: UIImage) -> some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFit()
    }

    private var magnify: some Gesture {
        MagnifyGesture()
            .updating($isPinching) { _, pinching, _ in pinching = true }
            .onChanged { zoom = settledZoom * $0.magnification }
    }

    private func settle(to scale: CGFloat) {
        settledZoom = scale
        withAnimation(.smooth(duration: DesignTokens.Duration.fast)) { zoom = scale }
    }
}
