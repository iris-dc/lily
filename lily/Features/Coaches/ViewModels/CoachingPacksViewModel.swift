import Foundation
import Observation

/// The packs on the Coaching pane, beside the pane's bookings: the requests for a pack that wait for the coach's
/// answer and the approved packs clients hold, read off the coach's side of the caller's packs (`PacksStore`),
/// and the three writes on them: an approval, a decline and the close of an approved pack. It holds no list of
/// its own: the store reads the coach's side by its own rules (stale by the lists' clock or once anything of
/// coaches changed, one request at a time) when the pane asks and, ahead of that and quietly, when the root
/// asks for the count in the pane's title; what is counted is read off what the store holds, with nothing asked
/// for a count. A write goes through the pack writer, which puts the pack as the backend answered it into the
/// store, so a row leaves the moment its write landed. A refusal was reported by the writer, which leaves the
/// store right either way: a pack that moved meanwhile (the request was withdrawn, the other side closed it) was
/// read back, so the row shows as the pack stands; for a pack the backend no longer has the writer recorded a
/// change, on which the pane reads the side again and the row leaves. A decline and a close cannot be taken back
/// and ask first.
@Observable
final class CoachingPacksViewModel {
    /// The request whose decline waits for the coach's word.
    var declining: SessionPack?
    /// The approved pack whose close waits for the coach's word.
    var closing: SessionPack?
    /// The packs a write is out for. Their buttons stay as they are; a second tap is dropped.
    private(set) var busy: Set<String> = []

    private let store: any PacksStore
    private let writer: any PackWriting
    private let logger: any Logging

    init(store: any PacksStore, writer: any PackWriting, logger: any Logging) {
        self.store = store
        self.writer = writer
        self.logger = logger
    }

    /// The coach's side of the caller's packs as the pane lays it out.
    var layout: CoachingPacks { CoachingPacks(packs: store.packs(as: .coach)) }
    /// Whether the store has said how the coach's side stands, with packs or by failing: until then the pane
    /// does not say that nothing waits.
    var hasAnswered: Bool { store.hasLoaded(as: .coach) || store.loadFailed(as: .coach) }
    /// The store's last word on the coach's side is an answer, not a failure.
    private var standsRead: Bool { store.hasLoaded(as: .coach) && !store.loadFailed(as: .coach) }

    /// The pane showing, the app coming back to it or anything of coaches changing under it: the store reads
    /// the coach's side unless what it holds is fresh. Answers whether the side stands read. After a failed
    /// read it does not, and the store told why, unless the read was made `quietly`: beside the pane's
    /// bookings, whose own failure speaks first (`CoachingPaneReads`).
    @discardableResult
    func loadIfStale(quietly: Bool = false) async -> Bool {
        await store.loadIfStale(as: .coach, quietly: quietly)
        return standsRead
    }

    /// Pull-to-refresh and Try again: always reads; `quietly` and the answer as for `loadIfStale`.
    @discardableResult
    func reload(quietly: Bool = false) async -> Bool {
        await store.reload(as: .coach, quietly: quietly)
        return standsRead
    }

    /// Whether the coach may answer the request now: it still waits as the store holds it, and no write is out
    /// for it.
    func canAnswer(_ pack: SessionPack) -> Bool {
        !busy.contains(pack.id) && (held(pack)?.canAnswer(as: .coach) ?? false)
    }

    /// Whether the coach may close the pack now: it is still approved as the store holds it, and no write is
    /// out for it.
    func canClose(_ pack: SessionPack) -> Bool {
        !busy.contains(pack.id) && (held(pack)?.canClose(as: .coach) ?? false)
    }

    /// Approves a request; answers whether it landed. From then on sessions can be booked from the pack.
    @discardableResult
    func approve(_ pack: SessionPack) async -> Bool {
        guard canAnswer(pack) else { return false }
        return await write(on: pack) { [writer] in await writer.approve(pack) }
    }

    /// A decline cannot be taken back, so it asks first.
    func askToDecline(_ pack: SessionPack) {
        guard canAnswer(pack) else { return }
        declining = pack
    }

    @discardableResult
    func decline(_ pack: SessionPack) async -> Bool {
        guard canAnswer(pack) else { return false }
        return await write(on: pack) { [writer] in await writer.decline(pack) }
    }

    /// Closing a pack ends it for both sides, so it asks first.
    func askToClose(_ pack: SessionPack) {
        guard canClose(pack) else { return }
        closing = pack
    }

    @discardableResult
    func close(_ pack: SessionPack) async -> Bool {
        guard canClose(pack) else { return false }
        return await write(on: pack) { [writer] in await writer.close(pack) }
    }

    /// The pack as the store holds it now on the coach's side, whatever a row drawn earlier still shows.
    private func held(_ pack: SessionPack) -> SessionPack? {
        store.packs(as: .coach).first { $0.id == pack.id }
    }

    /// One write through the pack writer; answers whether it landed. The writer keeps what the backend
    /// answered in the store, landed or refused, reported a failure, and recorded a change where the lists
    /// must be read again; nothing is read here.
    private func write(on pack: SessionPack, _ send: () async -> SessionPack?) async -> Bool {
        busy.insert(pack.id)
        defer { busy.remove(pack.id) }
        guard await send() != nil else {
            logger.debug(.coaches, "Pack \(pack.id) was not changed; its row follows what the writer left in the store")
            return false
        }
        return true
    }
}
