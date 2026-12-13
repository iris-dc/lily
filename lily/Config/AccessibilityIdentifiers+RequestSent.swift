import Foundation

/// Identifiers of the page a session request's sheet turns into once the request was sent; a UI test that reads
/// one mirrors the literal by hand.
nonisolated extension AccessibilityIdentifiers {
    /// The page, its card of the session with how the booking stands, and Done.
    static let requestSent = "request-sent"
    static let requestSentSummary = "request-sent-summary"
    static let requestSentStatus = "request-sent-status"
    static let requestSentDone = "request-sent-done"

    /// "Say hello": the section, its field and the send control beside it.
    static let sayHello = "say-hello"
    static let sayHelloField = "say-hello-field"
    static let sayHelloSend = "say-hello-send"

    /// One chip per ready line: `say-hello-line-first-session`, `-what-to-bring`, `-where-to-meet`.
    static func sayHelloLine(_ line: HelloLine) -> String {
        "say-hello-line-\(line.rawValue)"
    }
}
