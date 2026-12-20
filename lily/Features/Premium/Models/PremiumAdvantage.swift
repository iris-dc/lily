import Foundation

/// One thing Premium adds, as the offer lists it: a mark, a title and a line. The list is the one place the
/// advantages are named: add one here, with its copy in `AppBranding.Premium`, and every offer that explains
/// Premium shows it. An empty list means there is nothing to explain, and such an offer opens on the plans.
nonisolated struct PremiumAdvantage: Equatable, Identifiable, Sendable {
    let symbol: String
    let title: String
    let body: String

    var id: String { title }

    /// Read when asked, so it follows the language.
    static var all: [PremiumAdvantage] {
        typealias Copy = AppBranding.Premium
        return [
            PremiumAdvantage(symbol: DesignTokens.Symbols.premium, title: Copy.advantageMarkTitle, body: Copy.advantageMarkBody),
            PremiumAdvantage(symbol: DesignTokens.Symbols.premiumNew, title: Copy.advantageNewTitle, body: Copy.advantageNewBody),
            PremiumAdvantage(symbol: DesignTokens.Symbols.premiumSupport,
                             title: Copy.advantageSupportTitle,
                             body: Copy.advantageSupportBody),
        ]
    }
}
