import Foundation

/// The pack requests the caller sent from this device and never saw land, each under the id it went out with. A
/// pack asked for again, of the same coach and offer and on the same terms, goes out under that id, so the
/// backend answers the pack it already stored instead of storing a second one that waits beside it. Kept per
/// caller, longer than the sheet and the page the request was made on, and gone with the session. A hint: a lost
/// one costs a repeat its id and nothing else.
protocol PackRequestKeeping {
    /// The request for `pack` of `offer`: under the id an earlier one for the same coach, offer, length and pack
    /// went out with, while that one may still wait unseen; under a new id otherwise.
    func request(coachID: String, offer: CoachOffer, pack: OfferPack) -> PackRequest
    /// `request` is going out: its id is kept until the request is settled.
    func keep(_ request: PackRequest)
    /// The request under this id is known to have landed, or to have ended since: the id is spent, and the next
    /// request for the same pack is a new one.
    func settle(_ request: PackRequest)
}
