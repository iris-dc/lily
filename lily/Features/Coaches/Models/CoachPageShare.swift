import Foundation

/// What the share in the bar of a coach's page does.
nonisolated enum CoachPageShare: Equatable, Sendable {
    /// No coach is on screen yet and the page's read may still bring one: the action is there and off, so the
    /// bar's item is the same one when the coach arrives.
    case awaited
    /// Nothing to pass on, now or later: the read failed with nobody on screen, or the account is gone. The bar
    /// holds no share.
    case none
    /// Anyone's page: the link goes to the system's share.
    case link(ShareRequest)
    /// The caller's own page: the sheet with the QR code.
    case sheet

    /// Whether the bar holds the action at all.
    var isOffered: Bool { self != .none }
    /// Whether a tap on the action does anything yet.
    var isReady: Bool { self != .none && self != .awaited }
}

nonisolated extension ShareRequest {
    /// A coach's page for the system's share, named in the log by the coach's id, which is no secret.
    static func coachPage(_ link: URL, coachID: String) -> ShareRequest {
        ShareRequest(link: link, subject: "the page of coach \(coachID)")
    }
}
