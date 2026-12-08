import Foundation

/// The request for the chosen start, and what the pinned bar and the sheet read of it.
extension CoachScheduleViewModel {
    /// When the chosen session ends: its start plus the offer's length.
    var selectedEnd: Date? {
        guard let selectedStart, let offer else { return nil }
        return selectedStart.addingTimeInterval(TimeInterval(offer.minutes) * .minute)
    }

    /// Whether the device's clock differs from the coach's during the week on screen, so the page says whose
    /// clock the times are on.
    var showsOwnZone: Bool {
        let (device, coachZone) = (calendar.timeZone, coach.zone)
        return [week.start, week.end.addingTimeInterval(-1)].contains {
            device.secondsFromGMT(for: $0) != coachZone.secondsFromGMT(for: $0)
        }
    }

    /// The note of the request on the sheet.
    var note: String {
        get { request?.note ?? "" }
        set { request?.note = newValue }
    }

    var isNoteTooLong: Bool { request?.isNoteTooLong ?? false }
    var canSubmitRequest: Bool { request != nil && !isNoteTooLong && !isRequesting }

    /// Opens the request for the chosen start. A request keeps its id while its sheet is up, and one started again
    /// for the same session takes up the one before it, so a repeat after an answer that never arrived finds the
    /// stored booking instead of asking for a second.
    func beginRequest() {
        guard let offer, let selectedStart, request == nil else { return }
        if let lastRequest, lastRequest.agrees(with: offer), lastRequest.startsAt == selectedStart {
            request = lastRequest
        } else {
            request = BookingRequest(coachID: coach.id, offer: offer, startsAt: selectedStart)
        }
    }

    /// Sends the request. With the booking in hand, from the answer or because the writer found the earlier
    /// request under this id standing, the sheet closes and `onBooked` leads on. A refusal was reported by the
    /// writer; the sheet stays for another try unless the grid, read again, no longer offers the start.
    func submitRequest() async {
        guard let request, canSubmitRequest else { return }
        isRequesting = true
        let answer = await writer.request(request)
        isRequesting = false
        guard let booking = answer ?? bookings.booking(id: request.clientBookingId) else { return }
        hasBooked = true
        self.request = nil
        onBooked(booking)
    }
}
