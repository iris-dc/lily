import SwiftUI

/// A stored photo, filling the frame it is given: drawn in its first frame when the loader has it in memory,
/// faded in when it arrives. Until then, and when it cannot be had, the view is empty and what the caller put
/// under it shows through.
struct RemotePhotoView: View {
    let photo: RemotePhoto
    var variant: RemotePhoto.Variant = .thumb
    /// The longest side the photo has as the caller shows it, in points; the decode is sized to it. A photo that
    /// fills a frame of another shape is larger than the frame: its longest side, not the frame's.
    let side: CGFloat
    /// Whether the photo fills the frame, cut where it overhangs (a tile, a circle), or is shown whole inside it.
    var fills = true
    /// A light hairline round a photo drawn in a circle, there only once the photo is.
    var rimmed = false
    @Environment(\.photoLoader) private var loader
    @Environment(\.displayScale) private var displayScale
    @State private var loaded: Loaded?

    /// What a decode is of: a photo's address at a side. A view that grows asks again.
    private struct Request: Hashable {
        let address: URL
        let pixels: Int
    }

    private struct Loaded {
        let request: Request
        let image: UIImage
    }

    private var request: Request {
        Request(address: photo.url(variant), pixels: PhotoDecodeSide.pixels(forPoints: side, scale: displayScale))
    }

    private var image: UIImage? {
        let request = request
        if let loaded, loaded.request == request { return loaded.image }
        return loader?.memoryImage(for: request.address, side: request.pixels) ?? loaded.flatMap { held in
            // The same photo at the side it was shown at before stands in until the larger decode is there.
            held.request.address == request.address ? held.image : nil
        }
    }

    var body: some View {
        let image = image
        Color.clear
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: fills ? .fill : .fit)
                        .transition(.opacity)
                }
            }
            .clipped()
            .overlay {
                if rimmed, image != nil {
                    Circle().strokeBorder(Color.white.opacity(DesignTokens.Opacity.photoRim),
                                          lineWidth: DesignTokens.Layout.hairline)
                }
            }
            .animation(.easeInOut(duration: DesignTokens.Duration.fast), value: image != nil)
            .task(id: request) {
                let request = request
                guard let loader, loader.memoryImage(for: request.address, side: request.pixels) == nil else { return }
                if let arrived = await loader.image(for: request.address, side: request.pixels) {
                    loaded = Loaded(request: request, image: arrived)
                }
            }
    }
}

/// The side a photo is decoded at for a view: the view's pixels, rounded up to one of a handful of sides.
nonisolated enum PhotoDecodeSide {
    static func pixels(forPoints points: CGFloat, scale: CGFloat) -> Int {
        let needed = Int((points * scale).rounded(.up))
        let sides = AppConfig.Media.decodeSides
        return sides.first { $0 >= needed } ?? sides[sides.count - 1]
    }
}

extension EnvironmentValues {
    /// Where views get stored photos; `nil` where the root did not set it (a preview), and a photo there stays
    /// what stands in for it.
    @Entry var photoLoader: (any PhotoLoading)?
}
