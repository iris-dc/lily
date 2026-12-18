import Foundation

/// What a request's sheet is up for, as the sheet's host (`RequestSheetHost`) needs it: a session's request
/// with the page its form is filled on, or the model of "Get a pack".
protocol RequestSheetStanding: Identifiable {
    /// What the sheet says once the request went through.
    associatedtype Sent

    /// The request as a log line names it: its kind and the id it goes out under.
    var logName: String { get }
    /// Whether the request is out, or about to go out: its answer is still to come, whatever becomes of
    /// its sheet.
    var isOut: Bool { get }
    /// The request once it went through, as My sessions shows it: what a landing made for it carries.
    func sentRequest(of sent: Sent) -> SentRequest
    /// The sheet went down with the request still to send.
    func sheetClosedUnsent()
    /// The request went through and the caller is led nowhere: its sheet yielded to a screen they asked for.
    /// What the request was made on stands again as before it.
    func ledNowhere()
    /// Whether the sheet that says `sent` cannot close yet: something written on it is on its way.
    func holdsSheet(saying sent: Sent) -> Bool
}

extension RequestSheetStanding {
    func holdsSheet(saying sent: Sent) -> Bool { false }
}
