import Foundation

/// Identifiers of session packs on the booking side; a UI test that reads one mirrors the literal by hand.
nonisolated extension AccessibilityIdentifiers {
    /// "Get a pack": the sheet's summary, its three lines and its button; then the page it turns into, with the
    /// pack as a card and how the request stands.
    static let packRequestSummary = "pack-request-summary"
    static let packRequestTerms = "pack-request-terms"
    static let packRequestSubmit = "pack-request-submit"
    static let packRequestSent = "pack-request-sent"
    static let packRequestSentSummary = "pack-request-sent-summary"
    static let packRequestSentStatus = "pack-request-sent-status"

    /// "My packs" on My sessions.
    static let myPacks = "my-packs"

    /// A session booked from a pack: the line in the price's place on the request, and the switch back to the
    /// price.
    static let coachRequestPack = "coach-request-pack"
    static let coachRequestPaySingly = "coach-request-pay-singly"

    /// One row per pack of an offer on a coach's page: `coach-page-pack-<offer id>-<sessions>`.
    static func coachPagePack(offerID: String, sessions: Int) -> String {
        "coach-page-pack-\(offerID)-\(sessions)"
    }

    /// A pack's card on My sessions, its lines read as one, and what the card offers.
    static func myPack(_ id: String) -> String {
        "my-pack-\(id)"
    }

    static func myPackLines(_ id: String) -> String {
        "my-pack-lines-\(id)"
    }

    static func myPackBook(_ id: String) -> String {
        "my-pack-book-\(id)"
    }

    static func myPackClose(_ id: String) -> String {
        "my-pack-close-\(id)"
    }

    static func myPackWithdraw(_ id: String) -> String {
        "my-pack-withdraw-\(id)"
    }
}
