import Foundation

/// The pack writes every coaching screen shares, each run as a booking write is: a `TRY_AGAIN` repeated once, an
/// answer that was lost read back before anything is reported, the key event logged with ids only, the caller's
/// packs and every sibling screen told of the change, and a failure reported to the shared popup. A screen keeps
/// its own busy flag and acts on the answer. A session is booked from a pack through `BookingWriting.request`.
protocol PackWriting {
    /// Asks a coach for a pack. Answers the pending pack, also when this very request stood already (sent again
    /// after its answer was lost), or `nil` after a failure, which was reported.
    func request(_ request: PackRequest) async -> SessionPack?
    /// The coach approves a request. Answers the pack as it now stands, or `nil` after a failure, which was
    /// reported.
    func approve(_ pack: SessionPack) async -> SessionPack?
    /// The coach turns a request down.
    func decline(_ pack: SessionPack) async -> SessionPack?
    /// The person who asked takes a request back before it is answered.
    func cancel(_ pack: SessionPack) async -> SessionPack?
    /// Either side ends an approved pack; the sessions it has stay as they are.
    func close(_ pack: SessionPack) async -> SessionPack?
}
