import SwiftUI
import UIKit

/// A picture's pixels, so a test reads what was drawn where nobody looks at it: how wide the ink is, what colour
/// stands at a point, where two pictures differ.
@MainActor
struct Picture {
    struct Pixel: Equatable {
        let red: UInt8
        let green: UInt8
        let blue: UInt8
        let alpha: UInt8

        /// Near white and solid: the fill of a mark drawn in white.
        var isWhite: Bool { min(red, green, blue) > 200 && alpha > 200 }
    }

    /// The picture's size in pixels, and how many of them make a point.
    let width: Int
    let height: Int
    let scale: CGFloat
    private let bytes: [UInt8]

    init?(_ image: CGImage, scale: CGFloat) {
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress,
                                          width: image.width,
                                          height: image.height,
                                          bitsPerComponent: 8,
                                          bytesPerRow: image.width * 4,
                                          space: CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return true
        }
        guard drawn else { return nil }
        (width, height) = (image.width, image.height)
        self.scale = scale
        self.bytes = bytes
    }

    /// What SwiftUI draws of `content` standing alone, on nothing.
    static func drawing(_ content: some View, scale: CGFloat = 2) -> Picture? {
        let renderer = ImageRenderer(content: content)
        renderer.scale = scale
        return renderer.cgImage.flatMap { Picture($0, scale: scale) }
    }

    /// What a view in a window shows now, with everything in it.
    static func showing(_ view: UIView, scale: CGFloat = 2) -> Picture? {
        let format = UIGraphicsImageRendererFormat()
        (format.opaque, format.scale) = (false, scale)
        let image = UIGraphicsImageRenderer(bounds: view.bounds, format: format).image { _ in
            view.drawHierarchy(in: view.bounds, afterScreenUpdates: true)
        }
        return image.cgImage.flatMap { Picture($0, scale: scale) }
    }

    /// The pixel under a point of the picture, counted from its top left corner; `nil` outside it.
    func pixel(at point: CGPoint) -> Pixel? {
        let (column, row) = (Int(point.x * scale), Int(point.y * scale))
        guard (0..<width).contains(column), (0..<height).contains(row) else { return nil }
        return pixel(column: column, row: row)
    }

    private func pixel(column: Int, row: Int) -> Pixel {
        let start = (row * width + column) * 4
        return Pixel(red: bytes[start], green: bytes[start + 1], blue: bytes[start + 2], alpha: bytes[start + 3])
    }

    /// How wide, in points, the columns between the first and the last that hold ink stand; zero for an empty
    /// picture. Ink is anything drawn: the picture stands on nothing.
    var inkWidth: CGFloat {
        let inked = (0..<width).filter { column in (0..<height).contains { pixel(column: column, row: $0).alpha > 24 } }
        guard let first = inked.first, let last = inked.last else { return 0 }
        return CGFloat(last + 1 - first) / scale
    }

    /// Where the ink ends on the right, in points, in each band of rows that holds any, top to bottom: the lines
    /// of a text standing on nothing, each a band.
    var inkRightEdges: [CGFloat] {
        var (edges, open) = ([CGFloat](), Int?.none)
        for row in 0..<height {
            if let right = (0..<width).last(where: { pixel(column: $0, row: row).alpha > 24 }) {
                open = max(open ?? 0, right)
            } else if let ended = open {
                edges.append(CGFloat(ended + 1) / scale)
                open = nil
            }
        }
        if let open { edges.append(CGFloat(open + 1) / scale) }
        return edges
    }

    /// The box, in points, of the pixels that differ from `other`'s within the rows `band` (points from the top);
    /// `nil` where the two agree, or are not the same size.
    func difference(from other: Picture, in band: ClosedRange<CGFloat>) -> CGRect? {
        guard width == other.width, height == other.height else { return nil }
        let rows = max(0, Int(band.lowerBound * scale))..<min(height, Int(band.upperBound * scale))
        var (columns, lines) = ([Int](), [Int]())
        for row in rows {
            for column in 0..<width where pixel(column: column, row: row) != other.pixel(column: column, row: row) {
                columns.append(column)
                lines.append(row)
            }
        }
        guard let left = columns.min(), let right = columns.max(), let top = lines.min(), let bottom = lines.max() else {
            return nil
        }
        return CGRect(x: CGFloat(left) / scale,
                      y: CGFloat(top) / scale,
                      width: CGFloat(right + 1 - left) / scale,
                      height: CGFloat(bottom + 1 - top) / scale)
    }
}
