import Foundation

/// Several sessions of one offer at one price, as a coach lists it on the offer: the whole pack's price, in the
/// offer's own currency. Decodes the backend's shape directly. Money stays outside the app: a pack is an agreement
/// and a count.
nonisolated struct OfferPack: Hashable, Codable, Sendable {
    let sessions: Int
    let price: Price
}

/// What the backend accepts of an offer's packs, judged on the offer as it is stored, and what a pack saves.
nonisolated extension CoachOffer {
    /// The packs the offer lists; none for an offer without the key.
    var listedPacks: [OfferPack] { packs ?? [] }

    /// What the sessions of `pack` cost one by one; `nil` for a free offer, which has no packs.
    func priceOneByOne(of pack: OfferPack) -> Decimal? {
        guard let price, !price.isFree else { return nil }
        return price.amount * Decimal(pack.sessions)
    }

    /// The whole percent `pack` saves against its sessions one by one, rounded down so it never promises more
    /// than it gives; `nil` when it saves less than one percent, or the offer has no price to compare with.
    func saving(with pack: OfferPack) -> Int? {
        guard let whole = priceOneByOne(of: pack), whole > 0, pack.price.amount < whole else { return nil }
        var share = (whole - pack.price.amount) / whole * AppConfig.Coaches.percentScale
        var percent = Decimal()
        NSDecimalRound(&percent, &share, 0, .down)
        let saved = NSDecimalNumber(decimal: percent).intValue
        return saved >= 1 ? saved : nil
    }

    /// Whether the offer still lists `pack` exactly: what a pack request agreed to.
    func lists(_ pack: OfferPack) -> Bool {
        listedPacks.contains(pack)
    }

    /// Whether the offer's packs keep the backend's rules: at most `packsPerOffer`, only on an offer with a
    /// price, each with a count in range that no other pack of the offer has, and a price in the offer's
    /// currency that is more than nothing and no more than its sessions one by one.
    var hasValidPacks: Bool {
        let listed = listedPacks
        guard !listed.isEmpty else { return true }
        guard let price, !price.isFree, listed.count <= AppConfig.Coaches.packsPerOffer,
              Set(listed.map(\.sessions)).count == listed.count else {
            return false
        }
        return listed.allSatisfy { pack in
            AppConfig.Coaches.packSessionsRange.contains(pack.sessions)
                && pack.price.currencyCode == price.currencyCode
                && pack.price.amount > 0
                && Price.isAcceptable(amount: pack.price.amount)
                && pack.price.amount <= price.amount * Decimal(pack.sessions)
        }
    }
}
