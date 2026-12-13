import Foundation

/// One pack as the offer's editor fills it: how many sessions, and the whole pack's price as typed, in the offer's
/// own currency and locale. What is wrong with it is judged by the offer's draft (`CoachOfferDraft.issues(of:)`),
/// since the rules are about the offer's price and its other packs.
nonisolated struct OfferPackDraft: Identifiable, Sendable {
    enum Issue: CaseIterable, Hashable, Sendable {
        /// More packs than an offer may list.
        case tooManyPacks
        /// Packs on an offer without a price: there is nothing a pack could be cheaper than.
        case offerIsFree
        case sessionsOutOfRange
        /// Another pack of the offer holds the same number of sessions.
        case sessionsRepeated
        /// No price typed, or nothing as the price.
        case priceMissing
        /// Text in the price field that is not a number.
        case priceUnreadable
        case priceOutOfRange
        /// The pack costs more than its sessions one by one.
        case priceAboveSessions
    }

    /// The row's identity in the editor's list, the offer draft's to give; never on the wire and no part of
    /// what the pack is.
    let id: Int
    var sessions: Int
    /// What the coach typed as the whole pack's price.
    var priceText: String

    init(id: Int, sessions: Int, priceText: String = "") {
        self.id = id
        self.sessions = sessions
        self.priceText = priceText
    }
}

/// Two rows are the same pack when they say the same; where a row stands in the list is not part of it, so an
/// offer opened twice makes equal drafts.
nonisolated extension OfferPackDraft: Hashable {
    static func == (lhs: OfferPackDraft, rhs: OfferPackDraft) -> Bool {
        lhs.sessions == rhs.sessions && lhs.priceText == rhs.priceText
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(sessions)
        hasher.combine(priceText)
    }
}

/// The packs of an offer as its editor fills them, by the backend's rules: at most `packsPerOffer`, only on an
/// offer with a price, each with its own number of sessions and a price above nothing that is no more than the
/// sessions one by one.
nonisolated extension CoachOfferDraft {
    /// Whether the list takes another pack: only an offer with a price has any.
    var canAddPack: Bool { !isFree && packs.count < AppConfig.Coaches.packsPerOffer }

    /// A new row with a number of sessions no other row has, the usual sizes first, and no price yet.
    mutating func addPack() {
        guard canAddPack else { return }
        let taken = Set(packs.map(\.sessions))
        let range = AppConfig.Coaches.packSessionsRange
        let sessions = AppConfig.Coaches.suggestedPackSessions.first { !taken.contains($0) }
            ?? range.first { !taken.contains($0) }
            ?? range.lowerBound
        packs.append(OfferPackDraft(id: (packs.map(\.id).max() ?? -1) + 1, sessions: sessions))
    }

    mutating func removePack(id: Int) {
        packs.removeAll { $0.id == id }
    }

    /// The typed price of one pack as an amount; `nil` for an empty or unreadable text.
    func amount(of pack: OfferPackDraft) -> Decimal? {
        Price.parseAmount(pack.priceText, locale: locale)
    }

    /// The whole percent a pack saves against its sessions one by one, as the editor says it beside the row;
    /// `nil` while there is nothing to say (no price yet, no saving, an offer without a price).
    func saving(with pack: OfferPackDraft) -> Int? {
        guard let price = amount, let packPrice = amount(of: pack) else { return nil }
        let offer = CoachOffer(id: id, name: name, minutes: minutes, price: Price(amount: price, currencyCode: currencyCode))
        return offer.saving(with: OfferPack(sessions: pack.sessions, price: Price(amount: packPrice, currencyCode: currencyCode)))
    }

    /// What keeps one pack from being saved, in the order its row shows its fields: the sessions, then the price.
    func issues(of pack: OfferPackDraft) -> [OfferPackDraft.Issue] {
        var found: [OfferPackDraft.Issue] = []
        if !AppConfig.Coaches.packSessionsRange.contains(pack.sessions) { found.append(.sessionsOutOfRange) }
        let earlier = packs.prefix { $0.id != pack.id }
        if earlier.contains(where: { $0.sessions == pack.sessions }) { found.append(.sessionsRepeated) }
        return found + priceIssues(of: pack)
    }

    /// Everything the packs break: what is wrong with the list first, then each row's own, each issue once.
    var packIssues: [OfferPackDraft.Issue] {
        guard !packs.isEmpty else { return [] }
        var found: [OfferPackDraft.Issue] = []
        if packs.count > AppConfig.Coaches.packsPerOffer { found.append(.tooManyPacks) }
        if isKnownFree { found.append(.offerIsFree) }
        for issue in packs.flatMap(issues(of:)) where !found.contains(issue) {
            found.append(issue)
        }
        return found
    }

    /// The packs as they are stored, the smallest first, each priced in the offer's currency; a row without a
    /// readable price is left out, which `packIssues` has already named.
    var storedPacks: [OfferPack] {
        packs
            .compactMap { pack in
                amount(of: pack).map { OfferPack(sessions: pack.sessions, price: Price(amount: $0, currencyCode: currencyCode)) }
            }
            .sorted { $0.sessions < $1.sessions }
    }

    /// The rows of a stored offer's packs, in the offer's order, numbered from nothing.
    static func packDrafts(of offer: CoachOffer, locale: Locale) -> [OfferPackDraft] {
        offer.listedPacks.enumerated().map { index, pack in
            OfferPackDraft(id: index, sessions: pack.sessions, priceText: Price.inputText(pack.price.amount, locale: locale))
        }
    }

    /// The offer's own price is typed as nothing: empty, or a zero. A price that cannot be read is the offer's
    /// own issue, not this one.
    private var isKnownFree: Bool {
        priceText.trimmed.isEmpty || (amount.map { $0 <= 0 } ?? false)
    }

    private func priceIssues(of pack: OfferPackDraft) -> [OfferPackDraft.Issue] {
        guard let packPrice = amount(of: pack) else {
            return [pack.priceText.trimmed.isEmpty ? .priceMissing : .priceUnreadable]
        }
        guard packPrice > 0 else { return [.priceMissing] }
        guard Price.isAcceptable(amount: packPrice) else { return [.priceOutOfRange] }
        guard let price = amount, price > 0 else { return [] }
        return packPrice > price * Decimal(pack.sessions) ? [.priceAboveSessions] : []
    }
}
