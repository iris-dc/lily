import Foundation

/// A pack in words: its row on a coach's page, what it saves on the sheet that asks for one, and its terms as
/// every screen of either side says them.
nonisolated extension CoachOffer {
    /// "6%" in the app's language: what `pack` saves against its sessions one by one; `nil` when it saves nothing.
    func savingPercentText(with pack: OfferPack) -> String? {
        saving(with: pack).map { Self.savingText(percent: $0) }
    }

    /// "Pack of 5 · €210 · save 6%": a pack's row under the offer's price, the saving only where there is one.
    func packRowLine(_ pack: OfferPack) -> String {
        let saved = saving(with: pack).map { [Self.savingNote(percent: $0)] } ?? []
        return AppBranding.Groups.caption([AppBranding.Coaches.PlayerPacks.packOf(pack.sessions), pack.price.text] + saved)
    }
}

nonisolated extension OfferPack {
    /// "5 sessions for €210": the pack's terms, in the one wording both sides read them in on every screen,
    /// beside the pack's mark. The price keeps to one line.
    var termsLine: String { AppBranding.Coaches.PlayerPacks.sessionsFor(sessions, price: price.text.unbroken) }

    /// The terms of a pack that a conversation's row or a notice names in parts: whole where both are named,
    /// the part that is there where a backend sent one alone, `nil` with neither.
    static func termsLine(sessions: Int?, price: Price?) -> String? {
        if let sessions, let price { return OfferPack(sessions: sessions, price: price).termsLine }
        return sessions.map { AppBranding.Coaches.Dashboard.sessions($0) } ?? price?.text.unbroken
    }
}

nonisolated extension Booking {
    /// What a session taken from a pack says where its price would be told: "From your pack of 5" to the person
    /// who booked it, "From a pack of 5" to its coach; `nil` for a session asked for by itself. It stands on a
    /// line of its own and keeps to that line.
    func packLine(for reader: BookingRole) -> String? {
        packSessions.map { AppBranding.Coaches.PlayerPacks.sessionLine(packOf: $0, for: reader).unbroken }
    }

    /// What was asked for, on the offer's own line: the offer with its length and price, or for a session taken
    /// from a pack the offer and its length alone, the pack's line standing under it in the price's place.
    var offerFact: String {
        guard packSessions != nil else { return offerLine }
        return AppBranding.Groups.caption([offer.name, offer.lengthText.unbroken])
    }
}
