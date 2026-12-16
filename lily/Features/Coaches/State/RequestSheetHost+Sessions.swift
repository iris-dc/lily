import Foundation

/// A session's request on the tab's sheet: as it stood when the sheet was raised for it (its start and offer do
/// not change while it is up), and the page's model its form is filled on, which keeps a request closed unsent
/// for the next Continue and stands again when its request went through with nobody led on. The sent page
/// stays while a first message written on it is on its way.
struct SessionRequestStanding: RequestSheetStanding {
    let request: BookingRequest
    let form: CoachScheduleViewModel

    var id: String { request.clientBookingId }
    var logName: String { "request \(request.clientBookingId)" }

    func sentRequest(of sent: RequestSentModel) -> SentRequest {
        .session(id: sent.booking.id)
    }

    func sheetClosedUnsent() {
        form.requestSheetClosed()
    }

    func ledNowhere() {
        form.requestLedNowhere()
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
        takeDown(unsent: request.clientBookingId)
    }

    func say(_ sent: RequestSentModel, of request: BookingRequest, on form: CoachScheduleViewModel) {
        say(sent, of: SessionRequestStanding(request: request, form: form))
    }

    func leadOn(with booking: Booking) {
        leadOn(sheetDownFor: booking.id, named: "request \(booking.id)", showing: .session(id: booking.id))
    }
}
