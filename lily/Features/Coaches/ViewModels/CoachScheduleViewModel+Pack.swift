import Foundation

/// A session booked from a pack: which of the caller's packs the chosen offer's sessions come from, what the
/// pinned bar and the request's sheet say of it, the switch back to the price, and what the caller's packs, read
/// again, do to the request. A request is taken from the caller's pack of its offer unless they chose to pay for
/// it by itself: that holds whenever the packs answer, before the request was begun or after, so a request begun
/// while their read was out is not left at the price. While a read is out the request is not sent: what it is
/// paid from is still open.
extension CoachScheduleViewModel {
    /// The caller's pack of the chosen offer that a session can be booked from, the oldest first; `nil` when
    /// they hold none, and on a page that reads no packs.
    var bookablePack: SessionPack? {
        guard let offer else { return nil }
        return packs?.bookablePack(coachID: coach.id, offerID: offer.id)
    }

    /// A read of the caller's packs is out: the sheet stands a space where the price or the pack will be, until
    /// the read has answered, and sends nothing meanwhile.
    var awaitsPacks: Bool { packReadsOut > 0 }

    /// The pack the request on the sheet takes its session from: what the sheet says in the price's place;
    /// `nil` for a session paid for by itself.
    var requestPack: SessionPack? {
        guard let packID = request?.packID, let pack = bookablePack, pack.id == packID else { return nil }
        return pack
    }

    /// Whether the sheet offers the choice between the pack and the price: only while there is a pack to take
    /// the session from, and not once the request went through.
    var offersPackChoice: Bool { request != nil && sent == nil && bookablePack != nil }

    /// The sheet's switch "Pay for this one instead": on, the request names no pack and the price stands; off,
    /// the session is taken from the pack again. The choice stays with the request, also while its sheet is
    /// closed. A request that is out, or went through, was sent as it stood: the switch does nothing then.
    var paysSingly: Bool {
        get { request?.packID == nil }
        set {
            guard let request, sent == nil, !isRequesting else { return }
            singlyPaidRequestID = newValue ? request.id : nil
            settleRequestPack()
        }
    }

    /// The pack the session chosen on the grid would be taken from, for the pinned bar, which says what it has
    /// left as the request's sheet does: the caller's pack of the offer, unless the request for this session,
    /// up or kept, is one they chose to pay for by itself.
    var chosenSessionPack: SessionPack? {
        guard selectedStart != nil, let pack = bookablePack else { return nil }
        if let standing = request ?? resumableRequest, standing.id == singlyPaidRequestID { return nil }
        return pack
    }

    /// Reads the caller's packs unless their store holds an answer that is still good, then holds the request
    /// to what they say. Quietly: the page shows a coach's times, and a failure to read the packs beside them
    /// is told where the packs are shown.
    func loadPacks() async {
        guard let packs else { return }
        packReadsOut += 1
        await packs.loadIfStale(as: .booker, quietly: true)
        packReadsOut -= 1
        settleRequestPack()
    }

    /// Whether the request may go out as its sheet shows it, asked as its sending begins. A caller whose
    /// packs have not answered in this launch (their read beside the page failed, quietly) is not known to
    /// hold none: they are read again first, aloud, since the request waits on them. Without an answer
    /// nothing is sent, and the failure was told. An answer that takes the session from a pack changes what
    /// the sheet says, and that is not sent on a tap made before it was shown: the sheet stands with the pack
    /// and the switch for the next tap. A request whose sheet went down during the read has nothing shown to
    /// differ from: what became of it is its sender's to say.
    func paysAsShown() async -> Bool {
        guard let packs, !packs.hasLoaded(as: .booker) else { return true }
        let shown = request
        packReadsOut += 1
        await packs.reload(as: .booker)
        packReadsOut -= 1
        guard packs.hasLoaded(as: .booker) else {
            logger.warning(.coaches, "The caller's packs did not answer; the request for coach \(coach.id) is not sent")
            return false
        }
        holdRequestToPacks()
        guard let request, request.id == shown?.id else { return true }
        return request.packID == shown?.packID
    }

    /// Holds the request on the sheet to the caller's packs as they now stand: it names the pack a session of
    /// its offer can be booked from, the oldest first, unless the caller chose the price. So a pack that was
    /// read after the request was begun is its default all the same, and a request whose pack ended, or has
    /// none left, goes on to the caller's next pack of the offer, or to the price when there is none; the
    /// sheet then says so. A request that is out, or went through, is left as it was sent.
    func settleRequestPack() {
        guard !isRequesting else { return }
        holdRequestToPacks()
    }

    /// The request held to the packs, whether or not its sending has begun: `paysAsShown()` asks while it
    /// has, before anything went out.
    func holdRequestToPacks() {
        guard sent == nil, let request else { return }
        let choseThePrice = request.id == singlyPaidRequestID
        let pack = choseThePrice ? nil : bookablePack?.id
        guard request.packID != pack else { return }
        self.request?.packID = pack
        if let pack {
            logger.info(.coaches, "Request \(request.clientBookingId) for coach \(coach.id) is taken from pack \(pack)")
        }
        guard let spent = request.packID, !choseThePrice else { return }
        logger.info(.coaches, "Pack \(spent) gives no session any more; the request for coach \(coach.id) "
            + (pack == nil ? "falls back to the price" : "goes on to the caller's next pack"))
    }
}
