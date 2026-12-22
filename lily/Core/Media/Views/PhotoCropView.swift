import SwiftUI

/// A picked picture behind a round opening: dragged and pinched until the part inside is the one to keep. What is
/// kept is the opening's square, reported in the picture's unit square on every change; the round mask is how a
/// profile photo is drawn everywhere, so it is framed as one.
struct PhotoCropView: View {
    let image: UIImage
    @Binding var crop: CGRect
    /// The frame as the last finished gesture left it; `nil` until the opening is measured.
    @State private var frame: CropFrame?
    @GestureState private var pinch: CGFloat = 1
    @GestureState private var drag: CGSize = .zero

    var body: some View {
        GeometryReader { proxy in
            let side = max(min(proxy.size.width, proxy.size.height) - 2 * DesignTokens.Layout.screenMargin, 0)
            let live = standing(side: side).adjusted(magnifiedBy: pinch, movedBy: drag)
            // The opening keeps its size whatever the picture's: the picture overflows it and is clipped, and the
            // shade and the ring are laid over the opening, never over the picture.
            Color.clear
                .frame(width: side, height: side)
                .overlay {
                    Image(uiImage: image)
                        .resizable()
                        .frame(width: live.displayed.width, height: live.displayed.height)
                        .offset(live.offset)
                }
                .clipped()
                .overlay {
                    RoundOpening()
                        .fill(Color.black.opacity(DesignTokens.Opacity.cropShade), style: FillStyle(eoFill: true))
                }
                .overlay {
                    Circle()
                        .strokeBorder(Color.white.opacity(DesignTokens.Opacity.cropRing), lineWidth: DesignTokens.Layout.hairline)
                }
                .contentShape(.rect)
                .gesture(gestures(side: side))
                .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
                .onChange(of: live.unitRect, initial: true) { _, rect in crop = rect }
                // A new opening (a rotation, a split view) keeps the zoom and the part framed, at its new size.
                .onChange(of: side) { old, side in
                    frame = frame.map { held in
                        let scale = old > 0 ? side / old : 1
                        let moved = CGSize(width: held.offset.width * scale, height: held.offset.height * scale)
                        return CropFrame(pictureSize: image.size, side: side).adjusted(magnifiedBy: held.zoom, movedBy: moved)
                    }
                }
        }
        .accessibilityElement()
        .accessibilityLabel(AppBranding.Photos.cropTitle)
        .accessibilityIdentifier(AccessibilityIdentifiers.photoCropArea)
    }

    /// A pinch and a move at once. Each ends into the frame as it stands then, not as it stood when the gestures
    /// were made: a finger lifted from a pinch while the other moves on keeps the zoom, and the move ends on top.
    private func gestures(side: CGFloat) -> some Gesture {
        let magnify = MagnifyGesture()
            .updating($pinch) { value, state, _ in state = value.magnification }
            .onEnded { value in frame = standing(side: side).adjusted(magnifiedBy: value.magnification) }
        let move = DragGesture()
            .updating($drag) { value, state, _ in state = value.translation }
            .onEnded { value in frame = standing(side: side).adjusted(movedBy: value.translation) }
        return magnify.simultaneously(with: move)
    }

    /// The frame the last finished gesture left, or the picture as it first stands in an opening of `side`.
    private func standing(side: CGFloat) -> CropFrame {
        frame ?? CropFrame(pictureSize: image.size, side: side)
    }
}

/// The square with a round hole in it: filled even-odd, it shades everything the photo will not keep.
private struct RoundOpening: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path(rect)
        path.addEllipse(in: rect)
        return path
    }
}
