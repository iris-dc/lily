import Foundation
import Testing
@testable import lily

/// The catalog's plural keys that also carry a second argument, `%lld sessions for %@` and `%lld of %@ left`,
/// rendered through the lookup `localized(_:)` makes in languages whose forms differ: the count picks the form
/// and both arguments land in their places. The keys are spelled as `AppBranding.Coaches.PlayerPacks` spells
/// them, a number and then words; a context of its own keeps the process-wide `AppLocale` as it is.
@MainActor
struct PackPluralCatalogTests {
    private static func text(_ key: String.LocalizationValue, in language: AppLanguage) -> String {
        let context = AppLocale.Context(language: language, current: { Locale(identifier: "en_US") })
        return String(localized: key, bundle: context.bundle, locale: context.locale)
    }

    /// "5 treningów za €180": Polish has a form for one, for two to four, and for five and up.
    @Test func aPacksSizeForItsPriceTakesTheCountsFormInPolish() {
        let one = Self.text("\(1) sessions for \("€40")", in: .polish)
        let few = Self.text("\(2) sessions for \("€75")", in: .polish)
        let many = Self.text("\(5) sessions for \("€180")", in: .polish)

        #expect(one.hasPrefix("1 trening ") && one.hasSuffix("€40"), "\(one)")
        #expect(few.hasPrefix("2 treningi ") && few.hasSuffix("€75"), "\(few)")
        #expect(many.hasPrefix("5 treningów ") && many.hasSuffix("€180"), "\(many)")
    }

    @Test func aPacksSizeForItsPriceTakesTheCountsFormInSpanish() {
        let one = Self.text("\(1) sessions for \("€40")", in: .spanish)
        let other = Self.text("\(2) sessions for \("€75")", in: .spanish)

        #expect(one.hasPrefix("1 sesión ") && one.hasSuffix("€40"), "\(one)")
        #expect(other.hasPrefix("2 sesiones ") && other.hasSuffix("€75"), "\(other)")
    }

    /// "Zostały 2 z 5": the verb agrees with what is left, and the pack's size stands last.
    @Test func whatIsLeftOfAPackTakesTheCountsFormInPolish() {
        let one = Self.text("\(1) of \("5") left", in: .polish)
        let few = Self.text("\(2) of \("5") left", in: .polish)
        let many = Self.text("\(5) of \("10") left", in: .polish)

        #expect(one.hasPrefix("Został 1 ") && one.hasSuffix(" 5"), "\(one)")
        #expect(few.hasPrefix("Zostały 2 ") && few.hasSuffix(" 5"), "\(few)")
        #expect(many.hasPrefix("Zostało 5 ") && many.hasSuffix(" 10"), "\(many)")
    }

    @Test func whatIsLeftOfAPackTakesTheCountsFormInSpanish() {
        let one = Self.text("\(1) of \("5") left", in: .spanish)
        let other = Self.text("\(2) of \("5") left", in: .spanish)

        #expect(one.hasPrefix("Queda 1 ") && one.hasSuffix(" 5"), "\(one)")
        #expect(other.hasPrefix("Quedan 2 ") && other.hasSuffix(" 5"), "\(other)")
    }

    /// The keys this suite spells are the ones the app builds: for the same numbers the app's own functions,
    /// which read in the test run's English, answer what the lookup above answers in English.
    @Test func theKeysAreTheOnesTheAppBuilds() {
        let copy = AppBranding.Coaches.PlayerPacks.self

        #expect(copy.sessionsFor(5, price: "€180") == Self.text("\(5) sessions for \("€180")", in: .english))
        #expect(copy.left(2, of: 5) == Self.text("\(2) of \("5") left", in: .english))
    }
}
