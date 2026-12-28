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

    /// The page's request is out, or waits to go out, with its sheet down (it yielded to another screen):
    /// Continue is off until it is answered, and the bar says why.
    var awaitsItsRequest: Bool { isRequesting && request == nil }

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
    /// other: it is being left. Nor does one whose request is out, its sheet lowered for another screen: the
    /// answer still to come is that request's, and no other sheet is raised for it to land on.
    func beginRequest() {
        guard let offer, let selectedStart, request == nil, !hasBooked, !isRequesting else { return }
        // Chosen a while ago, perhaps: a start whose time came meanwhile would only be refused.
        guard CoachSlot.canBeAskedFor(selectedStart, at: now()) else { return readAfterAStartsTimeCame() }
        request = resumableRequest ?? BookingRequest(coachID: coach.id, offer: offer, startsAt: selectedStart)
        settleRequestPack()
        // No sheet, no request: a request left standing without one would turn every later Continue away.
        if let request, !sheet.raise(request, on: self) { self.request = nil }
    }

    /// Sends the request of the sheet Send was tapped on, once the caller's packs have answered what it is
    /// paid from (`paysAsShown()`). The wait for them is part of the sending: the sheet is locked and no other
    /// request is begun while it runs, and what goes out after it is that same request, still standing; one
    /// whose sheet went down meanwhile is not sent, and the caller is told so (`requestToSend(for:)`). With
    /// the booking in hand, from the answer or because the writer found the earlier request under this id
    /// standing, the sheet is handed what it then says ("Request sent"), and the caller is led on from there;
    /// with the sheet down by then, at once. An earlier request under this id that has ended (declined or
    /// cancelled since, with its answer never seen here) is no request sent: this one is asked anew, as it
    /// stands by then, under an id of its own. A refusal was reported by the writer; the sheet stays for
    /// another try unless the grid, read again, no longer offers the start. After a refused request that
    /// named a pack the caller's packs are read again, and one that can give no session any more leaves the
    /// request to their next pack of the offer, or to the price; any other refused request is held to the
    /// packs as they stand by then.
    func submitRequest() async {
        guard let submitted = request, canSubmitRequest else { return }
        isRequesting = true
        guard var request = await requestToSend(for: submitted) else {
            isRequesting = false
            sheet.cameToNothing(submitted)
            return
        }
        var booking = await send(request)
        if let earlier = booking, !earlier.holdsTime(now: now()) {
            logger.info(.coaches, "Request \(earlier.id) had ended before it was asked again; asking anew")
            request = (asItStands(request) ?? request).askedAnew()
            carryOn(as: request)
            booking = await send(request)
        }
        isRequesting = false
        guard let booking else {
            sheet.cameToNothing(request)
            if request.packID != nil {
                await loadPacks()
            } else {
                settleRequestPack()
            }
            return
        }
        hasBooked = true
        guard let standing = self.request else {
            // The sheet closed under the request (the grid, read meanwhile, showed its start taken, or a screen
            // was shown under it): nothing is left to say it on.
            sheet.leadOn(with: booking, of: request)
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

    /// What goes out for `submitted` once the caller's packs have answered: that request as it stands by
    /// then, on the sheet Send was tapped on. `nil` sends nothing. The packs' failure was told by their read,
    /// a pack they brought stands on the sheet for the next tap, and a note grown past its limit has its
    /// hint there. A sheet that went down during the wait (a screen shown under it, the start taken) leaves
    /// nothing to say it on: the caller tapped Send and is told that the request was not sent.
    private func requestToSend(for submitted: BookingRequest) async -> BookingRequest? {
        guard await paysAsShown() else { return nil }
        guard let standing = request, standing.id == submitted.id else {
            let id = submitted.clientBookingId
            logger.warning(.coaches, "Request \(id) was not sent: its sheet went down while the caller's packs were read")
            errorCenter.report(AppError.bookingRequestFailed)
            return nil
        }
        return standing.isNoteTooLong ? nil : standing
    }

    /// One sending of `request`: the booking the backend holds under its id, from the writer's answer or,
    /// when the earlier request under that id is the one that stands, from the caller's bookings.
    private func send(_ request: BookingRequest) async -> Booking? {
        await writer.request(request) ?? bookings.booking(id: request.clientBookingId)
    }

    /// `request` as it stands now, on its sheet or kept for the next Continue: what was typed into it while
    /// a sending was out is in it.
    private func asItStands(_ request: BookingRequest) -> BookingRequest? {
        if self.request?.id == request.id { return self.request }
        return lastRequest?.id == request.id ? lastRequest : nil
    }

    /// The request goes on under another id, where it stands: on its sheet, or kept for the next Continue
    /// when the sheet closed while it was out.
    private func carryOn(as anew: BookingRequest) {
        if request?.id == anew.id {
            request = anew
        } else if lastRequest?.id == anew.id {
            lastRequest = anew
        }
    }
}
