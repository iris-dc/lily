import Foundation
import Testing
@testable import lily

/// The pack copy whose keys carry a count and a second argument, `%lld sessions for %@` and `%lld of %@ left`,
/// read through the app's own functions (`AppBranding.Coaches.PlayerPacks`) in languages whose forms differ:
/// the count picks the form and both arguments land in their places. A key the app spelled otherwise than the
/// catalog (two numbers, say) would read as its English self in every language, and fail here. The language is
/// this test's task's alone (`AppLocale.scoped`); the process-wide `AppLocale` stays as it is.
@MainActor
struct PackPluralCatalogTests {
    private typealias Copy = AppBranding.Coaches.PlayerPacks

    /// What `copy` reads in `language`, in a region that formats numbers and prices the English way.
    private static func reading<Text>(in language: AppLanguage, _ copy: () -> Text) -> Text {
        let context = AppLocale.Context(language: language, current: { Locale(identifier: "en_US") })
        return AppLocale.$scoped.withValue(context, operation: copy)
    }

    /// "5 treningów za €180": Polish has a form for one, for two to four, and for five and up.
    @Test func aPacksSizeForItsPriceTakesTheCountsFormInPolish() {
        let (one, few, many) = Self.reading(in: .polish) {
            (Copy.sessionsFor(1, price: "€40"), Copy.sessionsFor(2, price: "€75"), Copy.sessionsFor(5, price: "€180"))
        }

        #expect(one.hasPrefix("1 trening ") && one.hasSuffix("€40"), "\(one)")
        #expect(few.hasPrefix("2 treningi ") && few.hasSuffix("€75"), "\(few)")
        #expect(many.hasPrefix("5 treningów ") && many.hasSuffix("€180"), "\(many)")
    }

    @Test func aPacksSizeForItsPriceTakesTheCountsFormInSpanish() {
        let (one, other) = Self.reading(in: .spanish) {
            (Copy.sessionsFor(1, price: "€40"), Copy.sessionsFor(2, price: "€75"))
        }

        #expect(one.hasPrefix("1 sesión ") && one.hasSuffix("€40"), "\(one)")
        #expect(other.hasPrefix("2 sesiones ") && other.hasSuffix("€75"), "\(other)")
    }

    /// "Zostały 2 z 5": the verb agrees with what is left, and the pack's size stands last.
    @Test func whatIsLeftOfAPackTakesTheCountsFormInPolish() {
        let (one, few, many) = Self.reading(in: .polish) {
            (Copy.left(1, of: 5), Copy.left(2, of: 5), Copy.left(5, of: 10))
        }

        #expect(one.hasPrefix("Został 1 ") && one.hasSuffix(" 5"), "\(one)")
        #expect(few.hasPrefix("Zostały 2 ") && few.hasSuffix(" 5"), "\(few)")
        #expect(many.hasPrefix("Zostało 5 ") && many.hasSuffix(" 10"), "\(many)")
    }

    @Test func whatIsLeftOfAPackTakesTheCountsFormInSpanish() {
        let (one, other) = Self.reading(in: .spanish) { (Copy.left(1, of: 5), Copy.left(2, of: 5)) }

        #expect(one.hasPrefix("Queda 1 ") && one.hasSuffix(" 5"), "\(one)")
        #expect(other.hasPrefix("Quedan 2 ") && other.hasSuffix(" 5"), "\(other)")
    }

    /// English keeps its form for one, and a task that scopes no language reads in the process's.
    @Test func englishKeepsItsFormForOne() {
        let one = Self.reading(in: .english) { Copy.sessionsFor(1, price: "€40") }

        #expect(one == "1 session for €40" && Copy.left(2, of: 5) == "2 of 5 left" && AppLocale.scoped == nil)
    }
}
