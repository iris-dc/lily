import Foundation

/// A legal document read in the app, and the way back to it from the sign-up footnote's link tokens
/// (`AppConfig.Legal`).
nonisolated enum LegalDocument: String, Identifiable, Hashable, Sendable {
    case terms, privacy

    var id: String { rawValue }

    init?(agreementURL: URL) {
        switch agreementURL {
        case AppConfig.Legal.termsLink: self = .terms
        case AppConfig.Legal.privacyLink: self = .privacy
        default: return nil
        }
    }
}
