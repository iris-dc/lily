import UIKit

#if DEBUG
/// Drawn stand-ins for the mock world's photos: a head-and-shoulders portrait whose colours follow the person's id,
/// and a handful of court scenes. JPEG bytes, as a stored photo is.
enum MockPhotoArt {
    private static let side: CGFloat = 512
    private static let quality: CGFloat = 0.8

    private struct Palette {
        let top: UIColor
        let bottom: UIColor
        let skin: UIColor
        let hair: UIColor
        let shirt: UIColor
    }

    private static let palettes = [
        Palette(top: hex(0x8A3040), bottom: hex(0x2A1016), skin: hex(0xE0B08C), hair: hex(0x3A2618), shirt: hex(0x22252C)),
        Palette(top: hex(0x46698C), bottom: hex(0x16202E), skin: hex(0xF0C7A8), hair: hex(0x8A5A2C), shirt: hex(0xE8E2DA)),
        Palette(top: hex(0x54754A), bottom: hex(0x141F12), skin: hex(0xC98F6A), hair: hex(0x1C1512), shirt: hex(0xB9433F)),
        Palette(top: hex(0xC09A48), bottom: hex(0x4A3414), skin: hex(0xEAC0A0), hair: hex(0x5A3520), shirt: hex(0xF4F1F2)),
        Palette(top: hex(0x74539A), bottom: hex(0x1C1226), skin: hex(0xF2CFB6), hair: hex(0xC9A05A), shirt: hex(0x2E4A66)),
        Palette(top: hex(0x35808A), bottom: hex(0x0E2226), skin: hex(0xA8744F), hair: hex(0x15100E), shirt: hex(0xF0B23A)),
    ]

    private static let courts: [(surround: UIColor, court: UIColor)] = [
        (hex(0x2F6B4A), hex(0xC4683F)),
        (hex(0x12314F), hex(0x2F86D0)),
        (hex(0x7A2A22), hex(0x3A8A4C)),
        (hex(0x3A2A4A), hex(0xC09A48)),
    ]

    /// A number that is the same for the same text on every launch, which `hashValue` is not.
    nonisolated static func stableIndex(of text: String) -> Int {
        text.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) % 9973 }
    }

    static func portrait(seed: String) -> Data {
        let palette = palettes[stableIndex(of: seed) % palettes.count]
        return draw { context, unit in
            fill(context, from: palette.top, to: palette.bottom)
            palette.shirt.setFill()
            UIBezierPath(ovalIn: CGRect(x: 10 * unit, y: 70 * unit, width: 80 * unit, height: 60 * unit)).fill()
            palette.skin.setFill()
            UIBezierPath(roundedRect: CGRect(x: 43.5 * unit, y: 55 * unit, width: 13 * unit, height: 19 * unit),
                         cornerRadius: 6 * unit).fill()
            UIBezierPath(ovalIn: CGRect(x: 32.5 * unit, y: 25.5 * unit, width: 35 * unit, height: 35 * unit)).fill()
            palette.hair.setFill()
            let hair = UIBezierPath()
            hair.move(to: CGPoint(x: 32 * unit, y: 44 * unit))
            hair.addQuadCurve(to: CGPoint(x: 50 * unit, y: 23 * unit), controlPoint: CGPoint(x: 29 * unit, y: 22 * unit))
            hair.addQuadCurve(to: CGPoint(x: 68 * unit, y: 44 * unit), controlPoint: CGPoint(x: 71 * unit, y: 22 * unit))
            hair.addQuadCurve(to: CGPoint(x: 50 * unit, y: 32 * unit), controlPoint: CGPoint(x: 64 * unit, y: 31 * unit))
            hair.addQuadCurve(to: CGPoint(x: 32 * unit, y: 44 * unit), controlPoint: CGPoint(x: 36 * unit, y: 31 * unit))
            hair.fill()
        }
    }

    static func scene(_ index: Int) -> Data {
        let colors = courts[abs(index) % courts.count]
        return draw { context, unit in
            fill(context, from: colors.surround, to: colors.surround.withAlphaComponent(0.6))
            let corners = [CGPoint(x: 14, y: 100), CGPoint(x: 86, y: 100), CGPoint(x: 68, y: 18), CGPoint(x: 32, y: 18)]
            let court = UIBezierPath()
            court.move(to: scaled(corners[0], unit))
            corners.dropFirst().forEach { court.addLine(to: scaled($0, unit)) }
            court.close()
            colors.court.setFill()
            court.fill()
            UIColor.white.setStroke()
            court.lineWidth = unit
            court.stroke()
            for (from, to) in courtLines {
                let line = UIBezierPath()
                line.move(to: scaled(from, unit))
                line.addLine(to: scaled(to, unit))
                line.lineWidth = unit
                line.stroke()
            }
            hex(0xE6F04A).setFill()
            let ball = CGPoint(x: 38 + CGFloat(abs(index) % 5) * 6, y: 66)
            let ballSide = 5.2 * unit
            let ballOrigin = CGPoint(x: (ball.x - 2.6) * unit, y: (ball.y - 2.6) * unit)
            UIBezierPath(ovalIn: CGRect(origin: ballOrigin, size: CGSize(width: ballSide, height: ballSide))).fill()
        }
    }

    /// The court's inner lines in the 100-unit grid: the net, the two service lines and the centre line.
    private static let courtLines = [
        (CGPoint(x: 23, y: 59), CGPoint(x: 77, y: 59)),
        (CGPoint(x: 27.5, y: 38.5), CGPoint(x: 72.5, y: 38.5)),
        (CGPoint(x: 18.5, y: 79.5), CGPoint(x: 81.5, y: 79.5)),
        (CGPoint(x: 50, y: 38.5), CGPoint(x: 50, y: 79.5)),
    ]

    /// A square picture drawn in a 100-unit grid.
    private static func draw(_ body: (CGContext, CGFloat) -> Void) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
        return renderer.jpegData(withCompressionQuality: quality) { body($0.cgContext, side / 100) }
    }

    private static func fill(_ context: CGContext, from top: UIColor, to bottom: UIColor) {
        let colors = [top.cgColor, bottom.cgColor] as CFArray
        let space = CGColorSpaceCreateDeviceRGB()
        guard let gradient = CGGradient(colorsSpace: space, colors: colors, locations: [0, 1]) else { return }
        context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: side * 0.7, y: side), options: [])
    }

    private static func scaled(_ point: CGPoint, _ unit: CGFloat) -> CGPoint {
        CGPoint(x: point.x * unit, y: point.y * unit)
    }

    private static func hex(_ value: Int) -> UIColor {
        UIColor(red: CGFloat((value >> 16) & 0xFF) / 255,
                green: CGFloat((value >> 8) & 0xFF) / 255,
                blue: CGFloat(value & 0xFF) / 255,
                alpha: 1)
    }
}
#endif
