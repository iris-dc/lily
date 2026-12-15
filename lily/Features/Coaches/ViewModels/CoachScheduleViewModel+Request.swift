import Foundation

/// The request for the chosen start, what the pinned bar and the sheet read of it, and how a request that went
/// through leads on.
extension CoachScheduleViewModel {
    /// When the chosen session ends: its start plus the offer's length.
    var selectedEnd: Date? {
        guard let selectedStart, let offer else { return nil }
        return selectedStart.addingTimeInterval(TimeInterval(offer.minutes) * .minute)
    }

    /// The note of the request on the sheet.
    var note: String {
        get { request?.note ?? "" }
        set { request?.note = newValue }
    }

    var isNoteTooLong: Bool { request?.isNoteTooLong ?? false }
    /// Not while the caller's packs are being read: the request would go out before it is known what it is
    /// paid from.
    var canSubmitRequest: Bool { request != nil && sent == nil && !isNoteTooLong && !isRequesting && !awaitsPacks }

    /// A first message is on its way from a request that was sent: its sheet stays until it is answered.
    var isSayingHello: Bool { sent?.isSending ?? false }

    /// The request of the sheet as it last closed, while it is for the session now chosen: what Continue takes
    /// up again.
    var resumableRequest: BookingRequest? {
        guard let lastRequest, let offer, lastRequest.agrees(with: offer), lastRequest.startsAt == selectedStart else {
            return nil
        }
        return lastRequest
    }

    /// Opens the request for the chosen start. A request keeps its id while its sheet is up, and one started again
    /// for the same session takes up the one before it, so a repeat after an answer that never arrived finds the
    /// stored booking instead of asking for a second. The request, new or taken up, is held to the caller's
    /// packs as they stand: taken from their pack of the offer where they hold one with a session left, unless
    /// they chose the price for it. A page whose request went through asks for no other: it is being left,
    /// and stands for a moment after its sheet has gone, Continue still on it.
    func beginRequest() {
        guard let offer, let selectedStart, request == nil, !hasBooked else { return }
        request = resumableRequest ?? BookingRequest(coachID: coach.id, offer: offer, startsAt: selectedStart)
        settleRequestPack()
    }

    /// Sends the request. With the booking in hand, from the answer or because the writer found the earlier
    /// request under this id standing, the sheet turns into "Request sent" and stays until the caller is done
    /// with it, which leads on once the sheet has gone. A refusal was reported by the writer; the sheet stays
    /// for another try unless the grid, read again, no longer offers the start. After a refused request that
    /// named a pack the caller's packs are read again, and one that can give no session any more leaves the
    /// request to their next pack of the offer, or to the price; any other refused request is held to the packs
    /// as they stand by then.
    func submitRequest() async {
        guard let request, canSubmitRequest else { return }
        isRequesting = true
        let answer = await writer.request(request)
        isRequesting = false
        guard let booking = answer ?? bookings.booking(id: request.clientBookingId) else {
            if request.packID != nil {
                await loadPacks()
            } else {
                settleRequestPack()
            }
            return
        }
        hasBooked = true
        guard self.request != nil else {
            // The sheet closed under the request (the grid, read meanwhile, showed its start taken): nothing is
            // left to say it on.
            logger.info(.coaches, "Request \(booking.id) went through after its sheet closed")
            leadOn(with: booking)
            return
        }
        sent = RequestSentModel(booking: booking, moment: now(), messaging: messaging, logger: logger, now: now)
        logger.info(.coaches, "Request \(booking.id) went through; its sheet says so")
    }

    /// Done on "Request sent": the sheet closes, as after a swipe down, and the caller is led on once it has
    /// gone. A tap while a first message is on its way is dropped, so the message's outcome is told on the sheet
    /// it was written on.
    func finishRequest() {
        guard sent != nil, !isSayingHello else { return }
        request = nil
    }

    /// The request's sheet closes, by Done, a swipe or Cancel. A request still being filled is kept for the next
    /// Continue on the same session; one that went through has said so, and the caller is led on once the sheet
    /// has gone. Once: after it no request opens here again.
    func requestSheetClosed(holding closed: BookingRequest) {
        guard let sent else {
            lastRequest = closed
            return
        }
        logger.info(.coaches, "The sent page of request \(sent.booking.id) closed")
        leadOn(with: sent.booking)
    }

    /// The view's word that the request's sheet has gone from the screen: a caller who waits to be led on is,
    /// when this call has returned, not within it. After a swipe the system clears the sheet's item and says the
    /// sheet has gone in one update, and a stack replaced in the update that clears the item of a sheet it
    /// presents is drawn by the sheet's own closing, growing in from a corner over black.
    func requestSheetGone() {
        // A request begun again before the sheet of the one before it had gone raises the sheet anew.
        requestSheetStands = request != nil
        guard !requestSheetStands, let landing else { return }
        self.landing = nil
        logger.info(.coaches, "The sheet of request \(landing.id) has gone; leading on")
        Task { [onBooked] in onBooked(landing) }
    }

    /// Leads the caller on with their booking, never under a sheet that is still up: the landing builds the
    /// tab's root anew, and a sheet told to close stands until that is done. The tap or the swipe is answered
    /// by the sheet leaving; the landing follows it.
    private func leadOn(with booking: Booking) {
        guard requestSheetStands else { return onBooked(booking) }
        landing = booking
    }
}
