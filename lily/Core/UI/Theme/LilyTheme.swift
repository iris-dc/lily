import SwiftUI

/// Semantic styling that isn't a plain color asset. Colors live in `Assets.xcassets` (`Color.lily*`).
enum LilyTheme {
    /// SF Pro with tight tracking is the design language every font here follows.
    enum Fonts {
        static var headline: Font { headline(scale: 1) }
        /// The landing headline at a fraction of its size, for a line that fits in one only when shrunk.
        static func headline(scale: CGFloat) -> Font {
            .system(size: DesignTokens.Typography.headlineSize * scale, weight: .bold)
        }
        static var screenTitle: Font { .system(.largeTitle, weight: .bold) }
        static var cardTitle: Font { .system(.title3, design: .default, weight: .semibold) }
        static var sectionTitle: Font { .system(.title2, design: .default, weight: .bold) }
        /// Medium, not semibold: a label inside a capsule already has the capsule's weight around it.
        static var button: Font { .system(.body, design: .default, weight: .medium) }
        /// The label of a button on a card (`lilyCardButton(_:)`): a size under a screen's own buttons, which
        /// would crowd a card's lines.
        static var cardButton: Font { .system(.subheadline, design: .default, weight: .medium) }
        /// The glyph of the floating create button: heavier and larger than button text so it reads from across the screen.
        static var floatingAction: Font { .system(.title2, design: .default, weight: .bold) }
        /// The name line of a row, tile or card over a caption: conversation rows, carousel tiles, the inbox cards, an entry.
        static var itemTitle: Font { .system(.body, design: .default, weight: .semibold) }
        static var caption: Font { .system(.footnote, design: .default, weight: .medium) }
        /// The caption set at `size` points whatever the type size, for a line that steps down to fit; a caller
        /// starts from `captionPointSize(at:)` and stops at a floor of its own.
        static func caption(ofSize size: CGFloat) -> Font { .system(size: size, weight: .medium, design: .default) }
        /// The point size `caption` is set at for a reader's type size.
        static func captionPointSize(at typeSize: DynamicTypeSize) -> CGFloat {
            let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(typeSize))
            return UIFont.preferredFont(forTextStyle: .footnote, compatibleWith: traits).pointSize
        }
        /// A digit in a one-time code's box.
        static var codeDigit: Font { .system(.title2, design: .default, weight: .semibold) }
        /// A sport's glyph inside its filled mark of `size` points (`AvatarCircle` with the sport tint).
        static func sportGlyph(size: CGFloat) -> Font {
            .system(size: size * DesignTokens.Layout.sportGlyphFraction, weight: .semibold)
        }
        /// Initials inside an avatar circle of `size` points.
        static func avatarInitials(size: CGFloat) -> Font {
            .system(size: size * DesignTokens.Layout.avatarInitialsFraction, weight: .bold)
        }
    }

    /// The one date-and-time style of the facts cards and match rows ("15 Jan 2027 at 18:30"), in the app language.
    /// A `static var`, never a `static let`: a `let` would freeze the first language.
    nonisolated enum DateStyles {
        static var dateTime: Date.FormatStyle { dateTime(locale: AppLocale.locale) }

        static func dateTime(locale: Locale) -> Date.FormatStyle {
            Date.FormatStyle(date: .abbreviated, time: .shortened, locale: locale)
        }

        /// The day alone, for what is past or far (a profile's shared history).
        static var date: Date.FormatStyle { Date.FormatStyle(date: .abbreviated, time: .omitted, locale: AppLocale.locale) }

        /// The time alone, for a finish on the start's own day.
        static var time: Date.FormatStyle { Date.FormatStyle(date: .omitted, time: .shortened, locale: AppLocale.locale) }

        /// A start inside the coming week, which its weekday names ("Tue 18:00").
        static var weekdayTime: Date.FormatStyle {
            Date.FormatStyle(locale: AppLocale.locale).weekday(.abbreviated).hour().minute()
        }

        /// A start further out, with its day and month ("9 Dec, 18:00").
        static var dayTime: Date.FormatStyle {
            Date.FormatStyle(locale: AppLocale.locale).day().month(.abbreviated).hour().minute()
        }
    }

    /// What a glass surface is made of: the system's material and how dark the layer under it is.
    nonisolated struct GlassSurface: Sendable {
        let material: Glass
        let underlay: Double

        func interactive() -> GlassSurface {
            GlassSurface(material: material.interactive(), underlay: underlay)
        }
    }

    /// The app's plain glass, the one surface of every card, field, chip and glass button: the system's own Liquid
    /// Glass, untouched, over a dark underlay. The glass takes its darkness from what it floats over, as it does
    /// everywhere. A black tint would darken it too, but a tint is the material's own, drawn when the system draws
    /// the material: an app back at the front shows its glass untinted for a moment.
    static var glass: GlassSurface {
        GlassSurface(material: .regular, underlay: DesignTokens.Opacity.glassUnderlay)
    }

    /// Glass that carries a colour (a sport's chip, a selected control): tinted, with no underlay to dull it.
    static func tintedGlass(_ color: Color) -> GlassSurface {
        GlassSurface(material: .regular.tint(color), underlay: 0)
    }

    /// The selected look of toggling glass controls (`ChoiceChip`): accent glass with a white label when on, the app's
    /// plain glass with an ink label when off. A control that is a sport's mark (a type bubble, a map pin) takes the
    /// sport fill instead (`sportSelection(isSelected:in:)`) and the label colour.
    static func selectionGlass(isSelected: Bool) -> GlassSurface {
        isSelected ? tintedGlass(.lilyAccent) : glass
    }

    static func selectionLabelColor(isSelected: Bool) -> Color {
        isSelected ? .white : .lilyInk
    }

    /// Ember mesh colors, row by row, for the 4x4 aurora. `intensities` scale each cell's opacity (ripple and breath).
    /// The app is dark-only for now, so there is a single palette: maroon mass and raspberry core on near-black.
    /// The core has its own colorset (`LilyAuroraCore`) so retuning the interactive accent leaves the background alone.
    static func auroraColors(intensities: [Double], layout: AuroraLayout = .landing) -> [Color] {
        zip(AuroraPalette.roles(for: layout), intensities).map { auroraColor(for: $0, intensity: $1) }
    }

    private static func auroraColor(for role: AuroraRole, intensity: Double) -> Color {
        switch role {
        case .surface:
            return .lilySurface
        case .mass(let density):
            return scaled(.lilyAccentDeep, opacity: AuroraPalette.massOpacity(density), by: intensity)
        case .core:
            return scaled(.lilyAuroraCore, opacity: DesignTokens.Aurora.coreOpacity, by: intensity)
        }
    }

    /// `opacity` times the cell's ripple `intensity`, clamped: a crest over a dense cell would otherwise exceed one.
    private static func scaled(_ color: Color, opacity: Double, by intensity: Double) -> Color {
        color.opacity(min(1, opacity * intensity))
    }
}
