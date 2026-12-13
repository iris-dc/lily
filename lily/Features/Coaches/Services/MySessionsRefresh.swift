import Foundation

/// Pull-to-refresh on My sessions: the caller's sessions read again, then their packs. A refresh that fails says
/// so once: the sessions speak for the pane, as its failed state does, so the packs are asked for only once the
/// sessions answered, and a connection that is not there earns one popup, not one per list.
struct MySessionsRefresh {
    let bookings: any BookingsStore
    let packs: any PacksStore

    func run() async {
        await bookings.reload()
        guard !bookings.loadFailed else { return }
        await packs.reload(as: .booker)
    }
}
