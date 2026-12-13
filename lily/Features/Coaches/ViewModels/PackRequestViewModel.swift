import Foundation
import Observation

/// "Get a pack": one request for one of an offer's packs, from the tap on its row to the page that says it was
/// sent. The request goes out under the id the device keeps for this coach, offer and pack (`PackRequestKeeping`):
/// the one an earlier request went out with when nobody saw that one land, on this sheet or on one before it, so
/// a repeat after an answer that never arrived finds the stored pack instead of asking for a second. With the
/// pack in hand, from the answer or because the earlier request under this id is the one that stands, the id is
/// spent and the sheet turns into "Request sent" (`sent`), staying until the caller is done with it; its
/// closing, by Done or a swipe, leads on once. A repeat that finds an earlier request ended (taken back, or
/// turned down) is no request sent: this one is asked anew, under an id of its own. A refusal was reported by the
/// writer and keeps the sheet for another try, unless the coach as the page behind then reads them no longer
/// offers this pack (`isOutdated(by:)`), which closes it as the schedule closes a request for an offer that
/// changed.
@Observable
final class PackRequestViewModel: Identifiable {
    /// One sheet, whatever id its request goes out under.
    let id = UUID()
    /// The coach and the offer as the page showed them when the pack's row was tapped.
    let coach: Coach
    let offer: CoachOffer
    /// The request as it goes out next.
    private(set) var request: PackRequest
    private(set) var isRequesting = false
    /// The pack as it now waits for the coach; `nil` until the request went through.
    private(set) var sent: SessionPack?
    /// The sheet is gone: a request that goes through from here on has nothing to say it on.
    private var isClosed = false
    private var hasLedOn = false

    private let requests: any PackRequestKeeping
    private let writer: any PackWriting
    private let packs: any PacksStore
    private let logger: any Logging
    private let onDone: @MainActor (SessionPack) -> Void

    init(coach: Coach,
         offer: CoachOffer,
         pack: OfferPack,
         requests: any PackRequestKeeping,
         writer: any PackWriting,
         packs: any PacksStore,
         logger: any Logging,
         onDone: @escaping @MainActor (SessionPack) -> Void = { _ in }) {
        self.coach = coach
        self.offer = offer
        request = requests.request(coachID: coach.id, offer: offer, pack: pack)
        self.requests = requests
        self.writer = writer
        self.packs = packs
        self.logger = logger
        self.onDone = onDone
    }

    var pack: OfferPack { request.pack }
    /// "6%": what the pack saves against its sessions one by one; `nil` when it saves nothing.
    var savingText: String? { offer.savingPercentText(with: pack) }
    var canSubmit: Bool { sent == nil && !isRequesting }

    /// Sends the request; a second tap while it is out is dropped. A refusal was reported by the writer and
    /// leaves the sheet as it is, the id kept for the next try. A request that goes through after its sheet
    /// closed leads on at once.
    func submit() async {
        guard canSubmit else { return }
        isRequesting = true
        var found = await send()
        if let earlier = found, earlier.endedAt != nil {
            logger.info(.coaches, "Pack request \(earlier.id) had ended before it was asked again; asking anew")
            requests.settle(request)
            request = requests.request(coachID: coach.id, offer: offer, pack: request.pack)
            found = await send()
        }
        isRequesting = false
        guard let landed = found, landed.endedAt == nil else { return }
        requests.settle(request)
        sent = landed
        logger.info(.coaches, "Pack request \(landed.id) went through; its sheet says so")
        if isClosed { leadOn() }
    }

    /// The sheet closed, by Done, a swipe or Cancel: a request that went through leads on, once; one still to
    /// send is let go, its id kept where it went out and nobody learnt what became of it.
    func sheetClosed() {
        isClosed = true
        leadOn()
    }

    /// Whether the coach as the page behind the sheet now reads them no longer offers what the sheet asks for:
    /// they take no bookings any more, or the offer no longer lists this pack, or lists it for sessions of
    /// another length. A request that went through has said so and stays whatever is read later.
    func isOutdated(by fresh: Coach?) -> Bool {
        guard sent == nil, let fresh else { return false }
        let stands = fresh.offer(id: offer.id).map { $0.lists(pack) && $0.minutes == offer.minutes } ?? false
        return !fresh.takesBookings || !stands
    }

    /// One sending of the request as it stands. Its id is kept first, since the answer may never arrive. Answers
    /// the pack the backend holds under the id: the writer's answer, or what the caller's packs hold when the
    /// earlier request under this id is the one that stands.
    private func send() async -> SessionPack? {
        requests.keep(request)
        let answer = await writer.request(request)
        return answer ?? packs.pack(id: request.clientPackId)
    }

    private func leadOn() {
        guard let sent, !hasLedOn else { return }
        hasLedOn = true
        logger.info(.coaches, "The sent page of pack request \(sent.id) closed; leading on")
        onDone(sent)
    }
}
