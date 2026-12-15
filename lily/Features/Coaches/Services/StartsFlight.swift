import Foundation

/// What one read of a coach's starts is for: the read, the offer whose starts they are where a page shows those
/// of several, and the coach-changes version it is asked at. Callers that ask the same share one request and
/// its outcome.
nonisolated struct StartsAsk: Hashable, Sendable {
    let read: StartsRead
    var offerID: String?
    let version: Int
}

/// The reads of starts one page has out, one at a time (`SingleFlight`, keyed by what the read is for). They
/// are the page's own, not its view's task's: a request runs in a task of its own, so a caller that is
/// cancelled (the view's task, restarted by every move) takes no request down with it, and asks for nothing
/// more. A read asked for while the same one is out waits for that one and shares its outcome; one asked for
/// while another is out waits, then decides anew, since the answer it waited for may have brought its week: a
/// week whose read is out is never asked for twice. `end()` is the page closing: the request that is out is
/// cancelled, and what waited behind it is dropped.
final class StartsFlight {
    /// What a run of the flight is for: a read asked for after the page ended its reads never joins one from
    /// before, which was cancelled.
    nonisolated private struct Run: Hashable, Sendable {
        let ask: StartsAsk
        let asOf: Int
    }

    private let flight = SingleFlight()
    /// The request that is out.
    private var request: Task<Void, Never>?
    /// How often the page ended its reads: what was asked for before the last time is nobody's any more.
    private var ended = 0

    /// Makes the read `ask` names, through `read`, and what `ask` names after it, until that is nothing or the
    /// read just made: a read that failed is not repeated here, and one that another need replaced while it
    /// waited gives way to that one.
    func run(ask: @escaping () -> StartsAsk?, read: @escaping (StartsAsk) async -> Void) async {
        await run(ask: ask, read: read, asOf: ended)
    }

    /// Asks for a read nobody waits for: it follows whatever is out.
    func follow(ask: @escaping () -> StartsAsk?, read: @escaping (StartsAsk) async -> Void) {
        let asOf = ended
        Task { await run(ask: ask, read: read, asOf: asOf) }
    }

    /// The page closed, or has nothing more to read: the request that is out is cancelled, and a read that
    /// waited for it is not made.
    func end() {
        ended += 1
        request?.cancel()
    }

    private func run(ask: @escaping () -> StartsAsk?, read: @escaping (StartsAsk) async -> Void, asOf: Int) async {
        var last: StartsAsk?
        while !Task.isCancelled, asOf == ended, let asked = ask(), asked != last {
            await flight.run(key: AnyHashable(Run(ask: asked, asOf: asOf))) { [self] in
                // Decided anew once the flight is this read's: the answer waited for may have brought the week.
                guard asOf == ended, ask() == asked else { return }
                let request = Task { await read(asked) }
                self.request = request
                await request.value
                self.request = nil
            }
            last = asked
        }
    }
}
