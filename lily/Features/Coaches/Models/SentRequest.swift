import Foundation

/// A request that went through, by what now waits for the coach on My sessions: the session's booking, or the
/// pack. What a landing made for a request carries, for the pane to show the request's card.
nonisolated enum SentRequest: Hashable, Sendable {
    case session(id: String)
    case pack(id: String)

    /// The section of My sessions whose heading a landing made for this request brings to the top of the page:
    /// the one its card stands in, among the sessions that wait for their coach or the caller's packs. `nil`
    /// while the card has not arrived there.
    func section(waiting: [Booking], packs: [String]) -> SessionsLandingSection? {
        switch self {
        case .session(let id): waiting.contains { $0.id == id } ? .waiting : nil
        case .pack(let id): packs.contains(id) ? .packs : nil
        }
    }
}

/// A section of My sessions a landing can bring to the top of the page; the name of its place on that page.
nonisolated enum SessionsLandingSection: Hashable, Sendable {
    case packs
    case waiting
}
