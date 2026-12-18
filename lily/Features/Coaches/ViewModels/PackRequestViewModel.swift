import Foundation
import Observation

/// "Get a pack": one request for one of an offer's packs, from the tap on its row to the page that says it was
/// sent. The request goes out under the id the device keeps for this coach, offer and pack (`PackRequestKeeping`):
/// the one an earlier request went out with when nobody saw that one land, on this sheet or on one before it, so
/// a repeat after an answer that never arrived finds the stored pack instead of asking for a second. With the
/// pack in hand, from the answer or because the earlier request under this id is the one that stands, the id is
/// spent and the sheet, which stands above the tab's stack (`PackSheetRaising`), is told: it turns into
/// "Request sent" and leads the caller on from there, or at once when it was down by then. A repeat that finds
/// an earlier request ended (taken back, or turned down) is no request sent: this one is asked anew, under an
/// id of its own. One that finds the pack approved (a kept id, taken up while the caller's packs were unread)
/// asks for nothing: the caller holds that pack, and the sheet is told the same way and says that instead
/// (`PackRequestSentPage`), with the way to it. Whoever wants another pack of the kind asks on a new sheet,
/// under a new id. A refusal was reported by the writer and keeps the sheet for another try, unless the coach
/// as their page then reads them no longer offers this pack (`isOutdated(by:)`), which closes it as the
/// schedule closes a request for an offer that changed.
@Observable
final class PackRequestViewModel: RequestSheetStanding {
    /// What its sheet says once the request went through: the pack as it waits.
    typealias Sent = SessionPack

    /// One sheet, whatever id its request goes out under.
    let id = UUID()
    /// The coach and the offer as the page showed them when the pack's row was tapped.
    let coach: Coach
    let offer: CoachOffer
    /// The request as it goes out next.
    private(set) var request: PackRequest
    private(set) var isRequesting = false
    /// The pack as it now waits for the coach, or as the caller holds it already; `nil` until either is known.
    private(set) var sent: SessionPack?

    private let requests: any PackRequestKeeping
    private let writer: any PackWriting
    private let packs: any PacksStore
    private let logger: any Logging
    private let sheet: any PackSheetRaising

    init(coach: Coach,
         offer: CoachOffer,
         pack: OfferPack,
         requests: any PackRequestKeeping,
         writer: any PackWriting,
         packs: any PacksStore,
         logger: any Logging,
         sheet: any PackSheetRaising) {
        self.coach = coach
        self.offer = offer
        request = requests.request(coachID: coach.id, offer: offer, pack: pack)
        self.requests = requests
        self.writer = writer
        self.packs = packs
        self.logger = logger
        self.sheet = sheet
    }

    var pack: OfferPack { request.pack }
    var logName: String { "pack request \(request.clientPackId)" }
    var isOut: Bool { isRequesting }
    /// "6%": what the pack saves against its sessions one by one; `nil` when it saves nothing.
    var savingText: String? { offer.savingPercentText(with: pack) }
    var canSubmit: Bool { sent == nil && !isRequesting }

    /// Sends the request; a second tap while it is out is dropped. A refusal was reported by the writer and
    /// leaves the sheet as it is, the id kept for the next try. A request that goes through is told to the
    /// sheet, which says so or, down by then, leads on at once; so is a pack the caller turns out to hold.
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
        guard let landed = found, landed.endedAt == nil else { return sheet.cameToNothing(self) }
        requests.settle(request)
        sent = landed
        if landed.canWithdraw(as: .booker) {
            logger.info(.coaches, "Pack request \(landed.id) went through")
        } else {
            logger.info(.coaches, "Pack \(landed.id) is the caller's already; nothing was asked")
        }
        sheet.say(landed, of: self)
    }

    func sentRequest(of sent: SessionPack) -> SentRequest {
        .pack(id: sent.id)
    }

    /// A request still to send is let go with its sheet: its id is kept where it went out and nobody learnt
    /// what became of it.
    func sheetClosedUnsent() {}

    /// The coach's page the pack was asked on needs no telling: it asks for nothing of its own.
    func ledNowhere() {}

    /// Whether the coach, as their page now reads them, no longer offers what the sheet asks for: they take no
    /// bookings any more, or the offer no longer lists this pack, or lists it for sessions of another length.
    /// Another coach's page says nothing of this one, and a request that went through has said so and stays
    /// whatever is read later.
    func isOutdated(by fresh: Coach?) -> Bool {
        guard sent == nil, let fresh, fresh.id == coach.id else { return false }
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
}
