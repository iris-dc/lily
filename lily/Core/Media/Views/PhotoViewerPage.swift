import SwiftUI

/// One photo of `PhotoViewer`, fitted to its page: pinch to magnify it up to `viewerMaxZoom` about the fingers, carry
/// it with one finger while it is magnified, double-tap to put it back. `onZoomed` tells the viewer when the photo is
/// magnified or being pinched, which is when a swipe must move the photo and not the pages. One element for
/// VoiceOver, which magnifies with its own zoom action.
struct PhotoViewerPage: View {
    let photo: RemotePhoto
    /// Width over height of the photo, which says how it fits the page and so how far it can be carried.
    let aspect: CGFloat
    let size: CGSize
    /// VoiceOver's name for the photo.
    let label: String
    /// Whether this is the page on screen; one that is swiped away goes back to its own size.
    let isShown: Bool
    let onZoomed: (Bool) -> Void
    /// The photo as it is drawn, and where the last gesture left it.
    @State private var zoom = PhotoZoom()
    @State private var settled = PhotoZoom()
    /// Where the fingers of the pinch under way, or of the last one, came down.
    @State private var pinchPoint = CGPoint.zero
    /// The photo as it stood when the pinch under way began: a pinch that joins a carry goes on from where the
    /// carry has the photo, not from where the carry started.
    @State private var pinchBase: PhotoZoom?
    /// Whether the carry under way ran into a pinch, which then owns the photo until every finger is up.
    @State private var carryMetAPinch = false
    /// Whether a pinch or a carry is under way; back to false however it ends, a cancel included.
    @GestureState private var isPinching = false
    @GestureState private var isCarrying = false
    @Environment(\.motion) private var motion

    private static let limits = PhotoZoom.Limits(most: DesignTokens.Layout.viewerMaxZoom,
                                                 rest: DesignTokens.Layout.viewerZoomRest)

    var body: some View {
        Color.clear
            .overlay {
                let side = max(size.width, size.height)
                ZStack {
                    // The small copy, which the page behind has shown, stands until the photo is there.
                    RemotePhotoView(photo: photo, variant: .thumb, side: side, fills: false)
                    RemotePhotoView(photo: photo, variant: .full, side: side, fills: false)
                }
                .scaleEffect(zoom.scale)
                .offset(zoom.offset)
            }
            .contentShape(.rect)
            // The carry is attached only to a magnified photo: at its own size a swipe is the pager's alone.
            .gesture(magnify, isEnabled: !settled.isZoomed)
            .gesture(magnify.simultaneously(with: carry), isEnabled: settled.isZoomed)
            .onTapGesture(count: 2) { land(PhotoZoom(), moving: motion.allowsMovement) }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityAddTraits(.isImage)
            .accessibilityZoomAction { action in
                let larger = settled.pinched(by: Self.limits.most, about: .zero)
                land(action.direction == .zoomIn ? larger : PhotoZoom(), moving: motion.allowsMovement)
            }
            .onChange(of: settled.isZoomed || isPinching, initial: true) { _, isZoomed in onZoomed(isZoomed) }
            // However a gesture ends, the photo lands from where the fingers had it.
            .onChange(of: isPinching) { _, pinching in
                guard !pinching else { return }
                pinchBase = nil
                land(zoom, about: pinchPoint)
            }
            .onChange(of: isCarrying) { _, carrying in
                guard !carrying else { return }
                carryMetAPinch = false
                // A pinch still under way keeps the photo; it lands when the pinch ends.
                if !isPinching { land(zoom, about: pinchPoint) }
            }
            .onChange(of: isShown) { _, isShown in
                if !isShown { land(PhotoZoom(), moving: false) }
            }
            // A page that changed its size (a turned or resized window) holds the photo inside the new one.
            .onChange(of: size) { land(settled, moving: false) }
    }

    private var magnify: some Gesture {
        MagnifyGesture()
            .updating($isPinching) { _, pinching, _ in pinching = true }
            .onChanged { value in
                let base = pinchBase ?? zoom
                pinchBase = base
                pinchPoint = CGPoint(x: value.startLocation.x - size.width / 2, y: value.startLocation.y - size.height / 2)
                zoom = base.pinched(by: value.magnification, about: pinchPoint)
            }
    }

    /// One finger moves a magnified photo. A pinch is a drag of two fingers as well: while one runs the carry
    /// stands aside, and a finger left down after it does not go on as a carry measured from before the pinch.
    private var carry: some Gesture {
        DragGesture()
            .updating($isCarrying) { _, carrying, _ in carrying = true }
            .onChanged { value in
                if isPinching { carryMetAPinch = true }
                if !carryMetAPinch { zoom = settled.dragged(by: value.translation) }
            }
    }

    /// Lands the photo inside its page. The way back from where the fingers left it follows their own move, so
    /// it may always travel; a double-tap and VoiceOver's zoom move it on their own and ask the motion preference.
    private func land(_ target: PhotoZoom, about point: CGPoint = .zero, moving: Bool = true) {
        let stage = PhotoZoom.Stage(page: size, aspect: aspect)
        let landed = target.settled(on: stage, within: Self.limits, about: point)
        settled = landed
        withAnimation(moving ? .smooth(duration: DesignTokens.Duration.fast) : nil) { zoom = landed }
    }
}
