import SwiftUI
import Testing
import UIKit
@testable import lily

/// The password's rule line with the sign-in step's action on it, as the layout has it: the action costs the
/// line no height while the two fit it, the rule steps down before the row takes a second line, never under its
/// floor and never cut, and the action stands under the rule where that is not enough and at the accessibility
/// sizes. The copy is the app's own, read in each language for this test's task alone (`AppLocale.scoped`).
@MainActor
struct PasswordRuleRowTests {
    /// The email form's column on a phone 375 pt wide: the column's 24 pt of padding on each side. The resting
    /// sheet is drawn smaller, not laid out narrower.
    private let column: CGFloat = 327
    /// The same column where Display Zoom makes such a phone 320 pt wide, the narrowest the app is laid out on.
    private let zoomedColumn: CGFloat = 272
    /// The same column on a phone 402 pt wide and on the widest phone.
    private let commonColumn: CGFloat = 354
    private let wholeColumn: CGFloat = 392

    private struct Copy {
        let rule: String
        let action: String
    }

    private func copy(in language: AppLanguage) -> Copy {
        let context = AppLocale.Context(language: language, current: { Locale(identifier: "en_US") })
        return AppLocale.$scoped.withValue(context) {
            Copy(rule: AppBranding.passwordHint(minimumLength: AppConfig.Auth.minimumPasswordLength),
                 action: AppBranding.PasswordReset.forgotAction)
        }
    }

    /// The height the content takes in a column `width` wide with all the room it wants under it.
    private func height(of content: some View, in width: CGFloat, at size: DynamicTypeSize = .large) -> CGFloat {
        let host = UIHostingController(rootView: content.frame(width: width).dynamicTypeSize(size))
        return host.sizeThatFits(in: CGSize(width: width, height: 10_000)).height
    }

    private func words(_ text: String, in width: CGFloat, at size: DynamicTypeSize = .large) -> CGFloat {
        height(of: Text(text).font(LilyTheme.Fonts.caption), in: width, at: size)
    }

    private func action(_ title: String) -> some View {
        Button(title) {}.lilyLineTextButton(font: LilyTheme.Fonts.caption)
    }

    private func row(_ copy: Copy, withAction: Bool) -> some View {
        PasswordRuleRow(rule: copy.rule, action: withAction ? action(copy.action) : nil)
    }

    /// The sign-in step is as tall with "Forgot password?" as it was without: the line under the password is the
    /// rule's one line, whichever of the seven languages it is read in.
    @Test(arguments: AppLanguage.allCases)
    func theActionCostsTheRulesLineNoHeight(language: AppLanguage) {
        let copy = copy(in: language)
        let alone = height(of: row(copy, withAction: false), in: column)

        #expect(alone == words(copy.rule, in: column), "the rule alone is its own line: \(copy.rule)")
        #expect(height(of: row(copy, withAction: true), in: column) == alone,
                "\(copy.rule) and \(copy.action) share the line in \(language.code)")
    }

    /// A type size up, where the sheet no longer rests half, the longer languages no longer fit the line whole
    /// on a 375 pt phone: the rule steps down and the row is still one line high.
    @Test(arguments: AppLanguage.allCases)
    func aSizeUpTheRuleGivesWayAndTheRowKeepsItsHeight(language: AppLanguage) {
        let copy = copy(in: language)
        let alone = height(of: row(copy, withAction: false), in: column, at: .xLarge)

        #expect(alone == words(copy.rule, in: column, at: .xLarge))
        #expect(height(of: row(copy, withAction: true), in: column, at: .xLarge) == alone, "\(language.code)")
    }

    /// The rule steps down only so far (`signInRuleMinimumScale`): Polish at the largest size short of the
    /// accessibility ones still shares the line on a common phone, Spanish, whose action is the longest, does not.
    @Test func pastWhatTheRuleGivesTheActionTakesItsOwnLine() {
        let size = DynamicTypeSize.xxxLarge
        let polish = copy(in: .polish), spanish = copy(in: .spanish)
        let line = words(polish.rule, in: commonColumn, at: size)

        #expect(height(of: row(polish, withAction: true), in: commonColumn, at: size) == line)
        #expect(height(of: row(spanish, withAction: true), in: commonColumn, at: size)
                == line + DesignTokens.Spacing.md + words(spanish.action, in: commonColumn, at: size))
    }

    /// Without an action the row is the rule as plain text, at every size: the steps that have none are as tall
    /// as they were.
    @Test(arguments: AppLanguage.allCases)
    func withoutAnActionTheRowIsTheRuleAlone(language: AppLanguage) {
        let copy = copy(in: language)
        for size in [DynamicTypeSize.large, .xLarge, .xxLarge, .xxxLarge, .accessibility1, .accessibility5] {
            #expect(height(of: row(copy, withAction: false), in: column, at: size) == words(copy.rule, in: column, at: size),
                    "\(language.code) at \(size)")
        }
    }

    /// The action is laid out as high as its words, not as a full control: its tap room takes no room in the layout.
    @Test func theActionIsAsHighAsItsWords() {
        let copy = copy(in: .english)

        #expect(height(of: action(copy.action), in: column) == words(copy.action, in: column))
        #expect(words(copy.action, in: column) < DesignTokens.Layout.controlHeight)
    }

    /// At the accessibility sizes, where the sheet is whole, nothing steps down: the action stands under the rule,
    /// a gap apart, as soon as the whole rule does not fit beside it.
    @Test(arguments: AppLanguage.allCases)
    func atTheAccessibilitySizesTheActionTakesItsOwnLine(language: AppLanguage) {
        let copy = copy(in: language)
        for size in [DynamicTypeSize.accessibility1, .accessibility5] {
            let rule = height(of: row(copy, withAction: false), in: wholeColumn, at: size)
            let action = words(copy.action, in: wholeColumn, at: size)

            #expect(height(of: row(copy, withAction: true), in: wholeColumn, at: size) == rule + DesignTokens.Spacing.md + action,
                    "\(language.code) at \(size): the rule, a gap, the action")
        }
    }

    /// Under a short proposal the action keeps its words' height: a column short of room cannot squeeze it to
    /// nothing and draw it over its neighbours.
    @Test func theActionKeepsItsHeightUnderAShortProposal() {
        let copy = copy(in: .english)
        let host = UIHostingController(rootView: action(copy.action))

        #expect(host.sizeThatFits(in: CGSize(width: column, height: 5)).height == words(copy.action, in: column))
    }

    /// The line turns by what fits, not by a size class: a column too narrow for both at the default size stacks
    /// them, and the same words in a column wide enough share the line.
    @Test func theLineTurnsByWhatFits() {
        let copy = copy(in: .english)
        let alone = height(of: row(copy, withAction: false), in: column)

        #expect(height(of: row(copy, withAction: true), in: 180) > alone, "too narrow for both")
        #expect(height(of: row(copy, withAction: true), in: column) == alone, "wide enough for both")
    }
}
