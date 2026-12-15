import Foundation

/// What stands under "To answer" on the Coaching pane, from the two lists that feed it, each by its own read:
/// the coach's bookings (the requests for a session and the new times clients proposed) and the packs asked of
/// the coach. What is counted is drawn: a request for a pack stands whatever the bookings' read came to, and the
/// bookings' own state, the wait for their first answer or the retry after a failed read, stands before it and
/// takes nothing away.
nonisolated struct CoachingToAnswer: Equatable, Sendable {
    /// What stands where the requests for a session would, while there is none to draw.
    enum Lead: Equatable, Sendable {
        /// The bookings have not answered yet: the space they are awaited in.
        case waiting
        /// The bookings could not be read and none is held: the retry.
        case failed
        /// Both lists answered and nothing waits: the one quiet line that says so.
        case nothing
    }

    let lead: Lead?
    /// The requests for a session, the nearest start first.
    let requests: [Booking]
    /// The requests for a pack, the one that has waited longest first.
    let packRequests: [CoachingPackRow]
    /// The new times clients proposed, the nearest start first.
    let proposals: [Booking]

    /// `bookings` is how the bookings' list stands; `packsAnswered` whether the packs' read has said anything,
    /// before which the block does not say that nothing waits.
    init(agenda: CoachingAgenda, packs: CoachingPacks, bookings: ListState, packsAnswered: Bool) {
        requests = agenda.requests
        packRequests = packs.requests
        proposals = agenda.proposals
        let waits = agenda.toAnswerCount + packs.toAnswerCount >= 1
        switch bookings {
        case .loading: lead = .waiting
        case .failed: lead = .failed
        case .empty, .content: lead = waits || !packsAnswered ? nil : .nothing
        }
    }

    /// The number beside the heading: every card and row under it, each once.
    var count: Int { requests.count + packRequests.count + proposals.count }

    /// Which cards and rows stand under the heading, by the ids of what they are about: what the leaving of
    /// one that was answered is animated on.
    var cards: [[String]] {
        [requests.map(\.id), packRequests.map(\.id), proposals.map(\.id)]
    }
}
