import Foundation

/// Where the sheet of a session request stands: above the page the request is made on, so the sheet outlives
/// that page once the request went through and the caller is led on under it. The page raises the sheet for a
/// request, takes it down when the request can no longer be asked for, and hands it over when the request went
/// through.
protocol RequestSheetRaising: AnyObject {
    /// Raises the sheet for `request`, whose form is filled on `form`, and answers whether it did: one sheet
    /// stands at a time.
    func raise(_ request: BookingRequest, on form: CoachScheduleViewModel) -> Bool
    /// `request` is no longer asked for (its start was taken, its offer changed, its coach takes no bookings):
    /// the page takes its sheet down, unless it already says the request was sent.
    func takeDown(_ request: BookingRequest)
    /// `request`, sent from `form`, went through: its sheet says so with `sent`, and the caller is led on from
    /// there. With that sheet down, see `leadOn(with:)`.
    func say(_ sent: RequestSentModel, of request: BookingRequest, on form: CoachScheduleViewModel)
    /// `request` went through, as `booking`, with its sheet down by then: the caller is led on at once, unless
    /// the sheet had yielded to a screen they asked for, which leads nowhere and has the page told so.
    func leadOn(with booking: Booking, of request: BookingRequest)
    /// `request` came to nothing: it was refused, or its sheet went down before it was sent. A sheet that
    /// yielded while it was out waits for no answer of it.
    func cameToNothing(_ request: BookingRequest)
}
