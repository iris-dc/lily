import Testing
import UIKit
@testable import lily

/// A sport's name is never cut in its bubble at the default text size: every name of every language fits the
/// smallest bubble a phone draws (a form's four across its narrowest row) a step short of as far as a bubble lets
/// it shrink (a text is shrunk in steps, so the last one is not counted on), a name of several words on its two
/// lines.
@MainActor
struct TypeBubbleNameFitTests {
    /// The narrowest form row, on the narrowest phone (`TypeBubbleSizeTests`).
    private static let narrowestRow: CGFloat = 295
    /// `caption2` at the default text size.
    private static let nameSize: CGFloat = 11
    /// The step kept to spare over the least scale.
    private static let spareScale: CGFloat = 0.05

    private static var smallestDiameter: CGFloat {
        HoneycombArrangement.metrics(width: narrowestRow,
                                     targetDiameter: DesignTokens.Layout.typeBubbleFormDiameter,
                                     gap: DesignTokens.Spacing.sm,
                                     columns: .init(fewest: DesignTokens.Layout.typeBubbleMinimumColumns,
                                                    most: DesignTokens.Layout.typeBubbleFormColumns)).diameter
    }

    private static func width(of text: String) -> CGFloat {
        let size = nameSize * (DesignTokens.Layout.typeBubbleLabelMinimumScale + spareScale)
        return (text as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: size, weight: .medium)]).width
    }

    /// One line for one word; the better of the ways to break several words over two lines.
    private static func leastWidth(of name: String) -> CGFloat {
        let words = name.split(separator: " ").map(String.init)
        guard words.count > 1 else { return width(of: name) }
        return (1..<words.count)
            .map { max(width(of: words[..<$0].joined(separator: " ")), width(of: words[$0...].joined(separator: " "))) }
            .min() ?? 0
    }

    @Test func theSmallestBubbleIsFourAcrossTheNarrowestRow() {
        #expect(abs(Self.smallestDiameter - 67.75) < 0.001)
    }

    @Test(arguments: AppLanguage.allCases)
    func everySportsNameFitsTheSmallestBubble(language: AppLanguage) {
        let context = AppLocale.Context(language: language)
        let room = Self.smallestDiameter - 2 * DesignTokens.Layout.typeBubbleLabelInset
        for type in EventType.known {
            let key = String.LocalizationValue(type.displayName)
            let name = String(localized: key, bundle: context.bundle, locale: context.locale)
            let needed = Self.leastWidth(of: name)
            #expect(needed <= room, "\(language.code): \(name) needs \(needed) pt of \(room)")
        }
    }

    /// The longest of them, so a catalog that lost its translations would not pass on English alone.
    @Test func theLongestNamesAreAmongThoseMeasured() {
        let ukrainian = AppLocale.Context(language: .ukrainian)
        let name = String(localized: "Martial arts", bundle: ukrainian.bundle, locale: ukrainian.locale)
        #expect(name == "Єдиноборства")
        #expect(Self.leastWidth(of: name) > 50)
    }
}
