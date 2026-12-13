import Foundation

/// One request for a pack, as its sheet fills it. `clientPackId` is chosen once and becomes the pack's id, so a
/// repeat after a lost answer finds the stored request instead of making a second one, and a repeat with other
/// details is refused rather than asked twice. The pack travels as the person saw it on the offer, with the
/// length of its sessions: the backend refuses one the coach has since changed, re-timed or taken off.
nonisolated struct PackRequest: Hashable, Sendable {
    let clientPackId: String
    let coachID: String
    /// The offer the pack is of, as the sheet showed it.
    let offer: CoachOffer
    /// The count and the price asked for, as the offer listed them.
    let pack: OfferPack

    init(coachID: String, offer: CoachOffer, pack: OfferPack, clientPackId: String = CoachOffer.newID()) {
        self.clientPackId = clientPackId
        self.coachID = coachID
        self.offer = offer
        self.pack = pack
    }

    /// Whether `stored` is this request as the backend keeps it, down to the length of a session: how a replay
    /// is told from a reused id, and a request whose answer was lost from another person's pack.
    func describes(_ stored: SessionPack) -> Bool {
        stored.id == clientPackId && stored.coachId == coachID && stored.offer.id == offer.id
            && stored.offer.minutes == offer.minutes && stored.terms == pack
    }
}

/// A request is one sheet's item: the id it was given at the start names it.
nonisolated extension PackRequest: Identifiable {
    var id: String { clientPackId }
}
