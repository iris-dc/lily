import Foundation

/// The request for the chosen start, what the pinned bar and the sheet read of it, and what becomes of its sheet.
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

    /// The request of the sheet as it last closed, while it is for the session now chosen: what Continue takes
    /// up again.
    var resumableRequest: BookingRequest? {
        guard let lastRequest, let offer, lastRequest.agrees(with: offer), lastRequest.startsAt == selectedStart else {
            return nil
        }
        return lastRequest
    }

    /// Opens the request for the chosen start and raises its sheet. A request keeps its id while its sheet is
    /// up, and one started again for the same session takes up the one before it, so a repeat after an answer
    /// that never arrived finds the stored booking instead of asking for a second. The request, new or taken
    /// up, is held to the caller's packs as they stand: taken from their pack of the offer where they hold one
    /// with a session left, unless they chose the price for it. A page whose request went through asks for no
    /// other: it is being left.
    func beginRequest() {
        guard let offer, let selectedStart, request == nil, !hasBooked else { return }
        request = resumableRequest ?? BookingRequest(coachID: coach.id, offer: offer, startsAt: selectedStart)
        settleRequestPack()
        // No sheet, no request: a request left standing without one would turn every later Continue away.
        if let request, !sheet.raise(request, on: self) { self.request = nil }
    }

    /// Sends the request. With the booking in hand, from the answer or because the writer found the earlier
    /// request under this id standing, the sheet is handed what it then says ("Request sent"), and the caller
    /// is led on from there; with the sheet down by then, at once. A refusal was reported by the writer; the
    /// sheet stays for another try unless the grid, read again, no longer offers the start. After a refused
    /// request that named a pack the caller's packs are read again, and one that can give no session any more
    /// leaves the request to their next pack of the offer, or to the price; any other refused request is held
    /// to the packs as they stand by then.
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
        guard let standing = self.request else {
            // The sheet closed under the request (the grid, read meanwhile, showed its start taken): nothing is
            // left to say it on.
            sheet.leadOn(with: booking)
            return
        }
        let sent = RequestSentModel(booking: booking, moment: now(), messaging: messaging, logger: logger, now: now)
        self.sent = sent
        logger.info(.coaches, "Request \(booking.id) went through; its sheet says so")
        sheet.say(sent, of: standing, on: self)
    }

    /// The request's sheet went down with the request unsent (Cancel, a swipe, a screen shown under it): the
    /// request is kept for the next Continue on the same session.
    func requestSheetClosed() {
        guard sent == nil else { return }
        request = nil
    }
}
