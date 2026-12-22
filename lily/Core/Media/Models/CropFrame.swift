import CoreGraphics

/// How a picture sits behind a square opening while it is framed: scaled to fill the opening at least, magnified
/// up to `maxZoom`, and moved only as far as it still covers the opening. Points on screen in, the kept part of the
/// picture out, in the picture's unit square.
nonisolated struct CropFrame: Equatable, Sendable {
    /// The picture's size; only its shape matters.
    let pictureSize: CGSize
    /// The opening's side on screen.
    let side: CGFloat
    private(set) var zoom: CGFloat = 1
    /// The picture's centre relative to the opening's.
    private(set) var offset: CGSize = .zero
    var maxZoom: CGFloat = AppConfig.Media.cropMaxZoom

    /// The picture's size on screen: its shorter side fills the opening at zoom one.
    var displayed: CGSize {
        let shorter = min(pictureSize.width, pictureSize.height)
        guard shorter > 0 else { return CGSize(width: side, height: side) }
        let scale = side / shorter * zoom
        return CGSize(width: pictureSize.width * scale, height: pictureSize.height * scale)
    }

    /// This frame magnified by `factor` and then moved by `translation`, kept within its limits.
    func adjusted(magnifiedBy factor: CGFloat = 1, movedBy translation: CGSize = .zero) -> CropFrame {
        var next = self
        next.zoom = min(max(zoom * factor, 1), maxZoom)
        // The point under the opening's centre stays there while the picture grows.
        let growth = next.zoom / zoom
        next.offset = CGSize(width: offset.width * growth + translation.width,
                             height: offset.height * growth + translation.height)
        return next.settled()
    }

    /// The part of the picture inside the opening, in the picture's unit square.
    var unitRect: CGRect {
        let shown = displayed
        guard shown.width > 0, shown.height > 0 else { return .unit }
        let width = side / shown.width
        let height = side / shown.height
        return CGRect(x: 0.5 - offset.width / shown.width - width / 2,
                      y: 0.5 - offset.height / shown.height - height / 2,
                      width: width,
                      height: height)
    }

    private func settled() -> CropFrame {
        var next = self
        let shown = displayed
        let reach = CGSize(width: max((shown.width - side) / 2, 0), height: max((shown.height - side) / 2, 0))
        next.offset = CGSize(width: min(max(offset.width, -reach.width), reach.width),
                             height: min(max(offset.height, -reach.height), reach.height))
        return next
    }
}
