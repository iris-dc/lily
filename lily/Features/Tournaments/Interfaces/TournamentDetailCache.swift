import Foundation

/// The tournament details the caller last saw, kept for a detail's first frame: a screen that opens on the detail it
/// showed last (or the one fetched ahead for it) draws everything at once, instead of the opener's copy with the
/// caller's team arriving a moment later and pushing the page down. A hint, never the truth: the screen still loads.
protocol TournamentDetailCache: AnyObject {
    func detail(id: String) -> TournamentDetail?
    func store(_ detail: TournamentDetail)
    func remove(id: String)
    /// The caller is out of a private group: its private tournaments are no longer there for them and leave the
    /// cache. Answers their ids, whose rooms go with them.
    @discardableResult
    func removePrivate(hostedIn groupID: String) -> [String]
}

/// Fetches ahead the details a list's tournaments will open on, into `TournamentDetailCache`. Returns at once: the
/// requests run on their own and a failure is nobody's popup, since nothing was asked for.
protocol TournamentDetailPreloading: AnyObject {
    func preload(_ tournaments: [Tournament])
}
