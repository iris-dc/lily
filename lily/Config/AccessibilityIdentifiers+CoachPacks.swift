import Foundation

/// Session packs on the coach's side: an offer's packs in its editor and where an offer is listed, the requests for
/// a pack under the Coaching pane's "To answer" and the pane's "Packs" section; UI tests mirror the literals by hand
/// (the test target cannot import the app).
nonisolated extension AccessibilityIdentifiers {
    /// The "Packs" part of an offer's editor.
    static let coachOfferPacks = "coach-offer-packs"
    static let coachOfferPackAdd = "coach-offer-pack-add"
    /// What stands under the editor's pack rows about the list itself: that it is full, or what it breaks.
    static let coachOfferPacksNote = "coach-offer-packs-note"
    /// The Coaching pane's section of the packs clients hold.
    static let coachingPacks = "coaching-packs"

    /// The parts of one pack's row in the editor, by the row's number in the draft.
    static func coachOfferPackSessions(_ row: Int) -> String {
        "coach-offer-pack-sessions-\(row)"
    }

    static func coachOfferPackPrice(_ row: Int) -> String {
        "coach-offer-pack-price-\(row)"
    }

    static func coachOfferPackCurrency(_ row: Int) -> String {
        "coach-offer-pack-currency-\(row)"
    }

    static func coachOfferPackRemove(_ row: Int) -> String {
        "coach-offer-pack-remove-\(row)"
    }

    /// The line under a row: what the pack comes to, or what keeps it from being saved.
    static func coachOfferPackLine(_ row: Int) -> String {
        "coach-offer-pack-line-\(row)"
    }

    /// A request for a pack under "To answer", by the pack's id, and its parts.
    static func coachingPackRequest(_ id: String) -> String {
        "coaching-pack-request-\(id)"
    }

    static func coachingPackPerson(_ id: String) -> String {
        "coaching-pack-person-\(id)"
    }

    static func coachingPackApprove(_ id: String) -> String {
        "coaching-pack-approve-\(id)"
    }

    static func coachingPackDecline(_ id: String) -> String {
        "coaching-pack-decline-\(id)"
    }

    /// The chat circle of a request's card: the conversation with the person who asks.
    static func coachingPackChat(_ id: String) -> String {
        "coaching-pack-chat-\(id)"
    }

    /// An approved pack under "Packs", what it has left and its close.
    static func coachingPack(_ id: String) -> String {
        "coaching-pack-\(id)"
    }

    static func coachingPackLeft(_ id: String) -> String {
        "coaching-pack-left-\(id)"
    }

    static func coachingPackClose(_ id: String) -> String {
        "coaching-pack-close-\(id)"
    }
}
