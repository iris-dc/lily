import Foundation

/// A session's request on the tab's sheet: as it stood when the sheet was raised for it (its start and offer do
/// not change while it is up), and the page's model its form is filled on, which keeps a request closed unsent
/// for the next Continue and stands again when its request went through with nobody led on. The sent page
/// stays while a first message written on it is on its way.
struct SessionRequestStanding: RequestSheetStanding {
    let request: BookingRequest
    let form: CoachScheduleViewModel

    /// The request's own id, which stays when it goes out under another.
    var id: String { request.id }
    var logName: String { "request \(request.clientBookingId)" }
    var isOut: Bool { form.isRequesting }

    func sentRequest(of sent: RequestSentModel) -> SentRequest {
        .session(id: sent.booking.id)
    }

    func sheetClosedUnsent() {
        form.requestSheetClosed()
    }

    func ledNowhere() {
        form.requestLedNowhere(after: request)
    }

    func holdsSheet(saying sent: RequestSentModel) -> Bool {
        sent.isSending
    }
}

/// The host of the session request's sheet.
typealias SessionRequestSheetHost = RequestSheetHost<SessionRequestStanding>

extension RequestSheetHost: RequestSheetRaising where Standing == SessionRequestStanding {
    func raise(_ request: BookingRequest, on form: CoachScheduleViewModel) -> Bool {
        raise(SessionRequestStanding(request: request, form: form))
    }

    func takeDown(_ request: BookingRequest) {
        takeDown(unsent: request.id)
    }

    func say(_ sent: RequestSentModel, of request: BookingRequest, on form: CoachScheduleViewModel) {
        say(sent, of: SessionRequestStanding(request: request, form: form))
    }

    func leadOn(with booking: Booking, of request: BookingRequest) {
        leadOn(sheetDownFor: request.id, named: "request \(booking.id)", showing: .session(id: booking.id))
    }

    func cameToNothing(_ request: BookingRequest) {
        forget(yielded: request.id)
    }
}
