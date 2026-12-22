import CoreGraphics

/// How far a photo opened full screen is magnified and where it was moved to: the scale about the page's centre and
/// the shift after it, so a point `c` of the fitted photo, measured from the centre, is drawn at `c * scale + offset`.
/// Once the fingers leave it, it is never smaller than it fits the page and never moved further than its own edge
/// reaches the page's: a photo shorter than the page stays centred that way until it has grown past it.
nonisolated struct PhotoZoom: Equatable, Sendable {
    /// The page a photo is shown on and the size the photo has fitted into it.
    struct Stage: Equatable, Sendable {
        let page: CGSize
        let photo: CGSize

        /// A photo of `aspect` (width over height) fitted whole into `page`.
        init(page: CGSize, aspect: CGFloat) {
            self.page = page
            guard aspect > 0, page.width > 0, page.height > 0 else {
                photo = page
                return
            }
            photo = aspect > page.width / page.height
                ? CGSize(width: page.width, height: page.width / aspect)
                : CGSize(width: page.height * aspect, height: page.height)
        }
    }

    /// How large a photo may get, and the scale under which it counts as not magnified at all.
    struct Limits: Equatable, Sendable {
        let most: CGFloat
        let rest: CGFloat
    }

    private(set) var scale: CGFloat = 1
    private(set) var offset: CGSize = .zero

    var isZoomed: Bool { scale > 1 }

    /// While two fingers are down: magnified about `point`, measured from the page's centre, so what was under
    /// the fingers stays under them.
    func pinched(by magnification: CGFloat, about point: CGPoint) -> PhotoZoom {
        var zoom = self
        zoom.scale = scale * magnification
        zoom.offset = CGSize(width: point.x - (point.x - offset.width) * magnification,
                             height: point.y - (point.y - offset.height) * magnification)
        return zoom
    }

    /// While one finger carries a magnified photo.
    func dragged(by translation: CGSize) -> PhotoZoom {
        var zoom = self
        zoom.offset = CGSize(width: offset.width + translation.width, height: offset.height + translation.height)
        return zoom
    }

    /// Where the fingers leave it. A scale past a limit comes back to it about `point`, where the fingers were, so
    /// what they held stays as near as the page allows; one that hardly left the photo's own size goes back to it,
    /// so two fingers resting on a photo do not hold the pages.
    func settled(on stage: Stage, within limits: Limits, about point: CGPoint = .zero) -> PhotoZoom {
        let target = min(max(scale, 1), limits.most)
        guard target >= limits.rest, scale > 0 else { return PhotoZoom() }
        var zoom = pinched(by: target / scale, about: point)
        zoom.scale = target
        let reach = CGSize(width: max(0, (stage.photo.width * target - stage.page.width) / 2),
                           height: max(0, (stage.photo.height * target - stage.page.height) / 2))
        zoom.offset = CGSize(width: min(max(zoom.offset.width, -reach.width), reach.width),
                             height: min(max(zoom.offset.height, -reach.height), reach.height))
        // Numbers no finger makes (an endless magnification) are no place to rest either.
        guard zoom.offset.width.isFinite, zoom.offset.height.isFinite else { return PhotoZoom() }
        return zoom
    }
}
