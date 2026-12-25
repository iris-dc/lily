import SwiftUI
import Testing
import UIKit
@testable import lily

/// The password's rule as it is drawn beside the sign-in step's action: read off a picture of the row, so a
/// rule cut with an ellipsis, squeezed, or set under its floor cannot pass on its height alone. The action is
/// stood in for by a clear box of its size, so the only ink in the picture is the rule's.
@MainActor
struct PasswordRuleRowInkTests {
    /// The email form's column on phones 320 (Display Zoom), 375, 390, 402, 420 and 440 pt wide.
    nonisolated private static let columns: [CGFloat] = [272, 327, 342, 354, 372, 392]
    nonisolated private static let sizes: [DynamicTypeSize] = [.large, .xLarge, .xxLarge, .xxxLarge]
    /// A picture is read at two pixels a point, so half a point is the least it can tell.
    private let scale: CGFloat = 2
    private let tolerance: CGFloat = 1

    private struct Copy {
        let rule: String
        let action: String
    }

    /// The lines the row may hold: the length a password needs, and what else the pool would refuse in the one
    /// typed, which replaces it while that stands.
    private enum Rule: CaseIterable {
        case length, edgeSpace, tooLong

        var line: String {
            switch self {
            case .length: AppBranding.passwordHint(minimumLength: AppConfig.Auth.minimumPasswordLength)
            case .edgeSpace: AppBranding.passwordEdgeSpaceHint
            case .tooLong: AppBranding.passwordTooLongHint(maximumLength: AppConfig.Auth.maximumPasswordLength)
            }
        }
    }

    /// Where a picture's drawn pixels begin and end across it, and how high the picture is, in points.
    private struct Ink {
        let minX: CGFloat
        let maxX: CGFloat
        let pictureHeight: CGFloat
        var width: CGFloat { maxX - minX }
    }

    private func copy(in language: AppLanguage, rule: Rule = .length) -> Copy {
        let context = AppLocale.Context(language: language, current: { Locale(identifier: "en_US") })
        return AppLocale.$scoped.withValue(context) {
            Copy(rule: rule.line, action: AppBranding.PasswordReset.forgotAction)
        }
    }

    private func size(of content: some View, in width: CGFloat, at size: DynamicTypeSize) -> CGSize {
        let host = UIHostingController(rootView: content.dynamicTypeSize(size))
        return host.sizeThatFits(in: CGSize(width: width, height: 10_000))
    }

    /// What is drawn of `content`; `nil` for an empty picture.
    private func ink(of content: some View, at size: DynamicTypeSize) -> Ink? {
        let renderer = ImageRenderer(content: content.dynamicTypeSize(size))
        renderer.scale = scale
        guard let image = renderer.cgImage else { return nil }
        let width = image.width, height = image.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress,
                                          width: width,
                                          height: height,
                                          bitsPerComponent: 8,
                                          bytesPerRow: width * 4,
                                          space: CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { return nil }
        let inked = (0..<width).filter { column in
            (0..<height).contains { row in pixels[(row * width + column) * 4 + 3] > 24 }
        }
        guard let first = inked.first, let last = inked.last else { return nil }
        return Ink(minX: CGFloat(first) / scale, maxX: CGFloat(last + 1) / scale, pictureHeight: CGFloat(height) / scale)
    }

    private func rule(_ text: String, font: Font) -> some View {
        Text(text).font(font).foregroundStyle(.secondary).lineLimit(1).fixedSize()
    }

    /// The rule as it stands with no action beside it: at its full size, the column wide, on as many lines as
    /// its words need. What the stacked row must draw above the action.
    private func ruleAlone(_ text: String, in column: CGFloat) -> some View {
        Text(text).font(LilyTheme.Fonts.caption).foregroundStyle(.secondary).frame(width: column, alignment: .leading)
    }

    /// The sizes the rule may be set at beside the action, as the tokens have them: its own, then a point at a
    /// time down to the floor.
    private func allowedSizes(at size: DynamicTypeSize) -> [CGFloat] {
        let full = LilyTheme.Fonts.captionPointSize(at: size)
        let floor = max(full * DesignTokens.Layout.signInRuleMinimumScale, DesignTokens.Layout.signInRuleMinimumPointSize)
        return Array(stride(from: full, through: floor, by: -1))
    }

    /// The room the step's action takes on the line.
    private func actionSize(_ copy: Copy, at size: DynamicTypeSize) -> CGSize {
        self.size(of: Button(copy.action) {}.lilyLineTextButton(font: LilyTheme.Fonts.caption), in: 10_000, at: size)
    }

    /// The row as the form lays it out, `column` wide, with a clear box where the action stands.
    private func row(_ copy: Copy, in column: CGFloat, at size: DynamicTypeSize) -> some View {
        let action = actionSize(copy, at: size)
        return PasswordRuleRow(rule: copy.rule, action: Color.clear.frame(width: action.width, height: action.height))
            .frame(width: column)
    }

    /// In every language, at every size short of the accessibility ones, on every phone width: the rule beside
    /// the action is as wide as its own words at one of the sizes it may be set at, so it is whole, unsqueezed
    /// and no smaller than the floor; and it ends a gap short of the action. Whether the row is one line is
    /// read off the same picture as the rule.
    @Test(arguments: AppLanguage.allCases)
    func theRuleIsDrawnWholeAtAnAllowedSizeOnEveryPhone(language: AppLanguage) throws {
        try expectTheRuleWhole(copy(in: language), named: language.code)
    }

    /// The same for the two lines that stand in for the length while the typed password has a space at an end
    /// or is too long: both are longer than the length's line, so they step down or stack sooner, and the
    /// longest of them takes two lines of its own on the narrowest screen at the largest size.
    @Test(arguments: AppLanguage.allCases)
    func theLinesOfARefusedPasswordAreDrawnWholeToo(language: AppLanguage) throws {
        for rule in [Rule.edgeSpace, .tooLong] {
            try expectTheRuleWhole(copy(in: language, rule: rule), named: "\(language.code), \(rule)")
        }
    }

    /// At the default size, on every phone but the zoomed one, a space typed at an end of the password does
    /// not turn the sign-in row to two lines: its longer line still stands beside the action. Spanish, whose
    /// action is the longest, is the exception and has a test of its own.
    @Test(arguments: AppLanguage.allCases.filter { $0 != .spanish })
    func atTheDefaultSizeTheLongerLinesKeepTheRowOnOneLine(language: AppLanguage) throws {
        for rule in [Rule.edgeSpace, .tooLong] {
            for column in Self.columns.dropFirst() {
                #expect(try isOneLine(copy(in: language, rule: rule), in: column), "\(language.code), \(rule) in \(column)")
            }
        }
    }

    /// In Spanish the line about spaces has no room beside the action on phones up to 402 pt wide, nor the
    /// line about the longest password on a 375 pt one: there the action goes under the rule while that line
    /// shows, and the rule is whole (the test above this pair).
    @Test func inSpanishTheLongerLinesPutTheActionUnderTheRuleOnTheNarrowerPhones() throws {
        let spaces = copy(in: .spanish, rule: .edgeSpace), longest = copy(in: .spanish, rule: .tooLong)

        #expect(try !isOneLine(spaces, in: 354) && isOneLine(spaces, in: 372))
        #expect(try !isOneLine(longest, in: 327) && isOneLine(longest, in: 342))
    }

    /// Whether the row is one line at the default size, read off its picture.
    private func isOneLine(_ copy: Copy, in column: CGFloat) throws -> Bool {
        let line = size(of: rule(copy.rule, font: LilyTheme.Fonts.caption), in: 10_000, at: .large)
        let drawn = try #require(ink(of: row(copy, in: column, at: .large), at: .large))
        return drawn.pictureHeight < line.height * 1.5
    }

    private func expectTheRuleWhole(_ copy: Copy, named name: String) throws {
        for size in Self.sizes {
            let whole = try allowedSizes(at: size).map { points in
                try #require(ink(of: rule(copy.rule, font: LilyTheme.Fonts.caption(ofSize: points)), at: size)).width
            }
            let line = self.size(of: rule(copy.rule, font: LilyTheme.Fonts.caption), in: 10_000, at: size)
            let action = actionSize(copy, at: size)
            for column in Self.columns {
                let drawn = try #require(ink(of: row(copy, in: column, at: size), at: size))
                let isOneLine = drawn.pictureHeight < line.height * 1.5
                let place = "\(name) at \(size) in \(column)"

                if isOneLine {
                    #expect(whole.contains { abs($0 - drawn.width) <= tolerance },
                            "\(place): the rule is \(drawn.width) pt of ink, its words whole are one of \(whole)")
                    let room = column - action.width - DesignTokens.Spacing.md
                    #expect(drawn.maxX <= room + tolerance, "\(place): clear of the action")
                } else {
                    let alone = try #require(ink(of: ruleAlone(copy.rule, in: column), at: size))
                    #expect(abs(alone.width - drawn.width) <= tolerance,
                            "\(place): stacked, the rule is \(drawn.width) pt of ink, alone at its full size \(alone.width)")
                    if whole[0] <= column {
                        #expect(abs(whole[0] - drawn.width) <= tolerance, "\(place): stacked, on one line of its own")
                    }
                }
            }
        }
    }

    /// A 320 pt screen at the default size, where a ratio alone would have set the rule at 9 pt. Spanish, whose
    /// two lines of words are the longest, has no room for both even at the floor: the action stands under a
    /// rule at its full size. Portuguese has room at the floor, 11 pt, and no lower.
    @Test func onAZoomedPhoneTheLongestLanguagesStackOrStopAtTheFloor() throws {
        let column = Self.columns[0]
        let spanish = copy(in: .spanish), portuguese = copy(in: .portuguese)
        let line = size(of: rule(spanish.rule, font: LilyTheme.Fonts.caption), in: 10_000, at: .large)
        let full = try #require(ink(of: rule(spanish.rule, font: LilyTheme.Fonts.caption), at: .large))
        let floor = DesignTokens.Layout.signInRuleMinimumPointSize
        let atTheFloor = try #require(ink(of: rule(portuguese.rule, font: LilyTheme.Fonts.caption(ofSize: floor)), at: .large))

        let stacked = try #require(ink(of: row(spanish, in: column, at: .large), at: .large))
        let stepped = try #require(ink(of: row(portuguese, in: column, at: .large), at: .large))

        #expect(stacked.pictureHeight > line.height * 1.5, "Spanish: two lines")
        #expect(abs(stacked.width - full.width) <= tolerance, "with the rule at its full size")
        #expect(stepped.pictureHeight < line.height * 1.5, "Portuguese: one line")
        #expect(abs(stepped.width - atTheFloor.width) <= tolerance, "with the rule at the floor")
    }

    /// On a step with no action the rule stands at the row's leading edge and the row is as wide as its column,
    /// as it did when the row was a line with nothing trailing on it.
    @Test func withoutAnActionTheRuleStandsAtTheLeadingEdgeOfTheWholeRow() throws {
        let copy = copy(in: .english)
        let column = Self.columns[3]
        let alone = PasswordRuleRow(rule: copy.rule)

        let drawn = try #require(ink(of: alone.frame(width: column), at: .large))

        #expect(drawn.minX <= 2, "leading, not centred: the ink begins at \(drawn.minX)")
        #expect(size(of: alone, in: column, at: .large).width == column)
    }

    /// The floor is in points as well as in scale: at the default size the rule is never set under 11 pt,
    /// though 0.7 of its 13 would be 9.
    @Test func theFloorIsElevenPointsAtTheDefaultSize() {
        #expect(allowedSizes(at: .large) == [13, 12, 11])
        #expect(allowedSizes(at: .xxxLarge).last == 14, "0.7 of 19 is 13.3: whole points stop at 14")
    }
}
