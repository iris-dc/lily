import Foundation

/// What one pack of an offer comes to, in the one line the coach's own screens say it in: how many sessions, the
/// whole pack's price and, where the pack is cheaper than its sessions one by one, the whole percent it saves
/// ("5 sessions for €180 · save 10%"). The offer's editor says it under a pack's row as it is typed; the offers list
/// and the become-a-coach flow's last look say it of a stored offer's packs.
nonisolated struct CoachOfferPackSummary: Identifiable, Equatable, Sendable {
    let sessions: Int
    /// The whole pack's price, in the offer's currency.
    let price: Price
    /// The whole percent saved against the sessions one by one; `nil` when the pack saves nothing.
    let saving: Int?

    /// An offer lists one pack per number of sessions.
    var id: Int { sessions }

    /// A pack as its offer lists it.
    init(offer: CoachOffer, pack: OfferPack) {
        sessions = pack.sessions
        price = pack.price
        saving = offer.saving(with: pack)
    }

    /// A pack's row as the editor holds it; `nil` while its price is not an amount above nothing, when there is
    /// no price to say.
    init?(draft: CoachOfferDraft, pack: OfferPackDraft) {
        guard let amount = draft.amount(of: pack), amount > 0 else { return nil }
        sessions = pack.sessions
        price = Price(amount: amount, currencyCode: draft.currencyCode)
        saving = draft.saving(with: pack)
    }

    /// The packs of a stored offer, in the offer's order.
    static func summaries(of offer: CoachOffer) -> [CoachOfferPackSummary] {
        offer.listedPacks.map { CoachOfferPackSummary(offer: offer, pack: $0) }
    }

    /// "5 sessions for €180": what the pack is, without what it saves, in the words every screen says a pack's
    /// terms in.
    var terms: String { OfferPack(sessions: sessions, price: price).termsLine }

    /// The terms and, where there is one, the saving, in the words a player reads it in.
    var line: String {
        guard let saving else { return terms }
        return AppBranding.Groups.caption([terms, CoachOffer.savingNote(percent: saving)])
    }
}

/// What stands under a pack's row in the offer's editor.
nonisolated enum CoachOfferPackNote: Equatable, Sendable {
    /// What the pack comes to, said quietly.
    case summary(CoachOfferPackSummary)
    /// The first rule the row breaks, which keeps the offer from being saved.
    case issue(OfferPackDraft.Issue)
}

/// What the offer's editor says about the packs it holds, beside the draft's own rules (`OfferPackDraft.swift`).
nonisolated extension CoachOfferDraft {
    /// Whether the editor shows packs at all: only an offer with a price has any. Rows left on an offer whose
    /// price was taken away stay, to be removed.
    var showsPacks: Bool { !isFree || !packs.isEmpty }

    /// The list holds as many packs as an offer may list, and nothing is wrong with that.
    var packsAreFull: Bool { !isFree && packs.count == AppConfig.Coaches.packsPerOffer }

    /// What stands under a pack's row: the first rule the row breaks, else what the pack comes to.
    func packNote(under pack: OfferPackDraft) -> CoachOfferPackNote? {
        if let issue = issues(of: pack).first { return .issue(issue) }
        return CoachOfferPackSummary(draft: self, pack: pack).map(CoachOfferPackNote.summary)
    }

    /// The first rule the list itself breaks, as opposed to one of its rows: more packs than an offer may list,
    /// or packs on an offer without a price.
    var packListIssue: OfferPackDraft.Issue? {
        packIssues.first { $0 == .tooManyPacks || $0 == .offerIsFree }
    }
}
