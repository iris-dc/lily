import Foundation

/// The reads behind the Coaching pane as one look with one voice: the coach's bookings, beside them the packs
/// asked of the coach and, for a refresh, the own coach, whose rating the week's line shows. The two lists are
/// asked together and each keeps its own state, so one that failed takes nothing from the other. A look that
/// failed is told once: the bookings' read tells its own failure; the packs are read quietly beside it, and their
/// failure is told only when the bookings had none to tell; the own coach is read once both lists answered.
struct CoachingPaneReads {
    let bookings: CoachingDashboardViewModel
    let packs: CoachingPacksViewModel
    let ownCoach: any CoachProfileStore

    /// The pane showing, the app coming back to it or anything of coaches changing under it: each list is read
    /// unless what is held of it is fresh. Answers whether both stand read.
    @discardableResult
    func loadIfStale() async -> Bool {
        let (bookings, packs) = (self.bookings, self.packs)
        async let list = bookings.loadIfStale()
        async let asked = packs.loadIfStale(quietly: true)
        let (answered, _) = await (list, asked)
        return await tellPacks(after: answered)
    }

    /// Try again: both lists are read. Answers whether both stand read.
    @discardableResult
    func reload() async -> Bool {
        let (bookings, packs) = (self.bookings, self.packs)
        async let list = bookings.reload()
        async let asked = packs.reload(quietly: true)
        let (answered, _) = await (list, asked)
        return await tellPacks(after: answered)
    }

    /// Pull-to-refresh: both lists, then the own coach, which is not asked after a list that failed.
    func refresh() async {
        guard await reload() else { return }
        await ownCoach.reload()
    }

    /// The packs' turn to speak. After a failed read of the bookings they have none: that failure was told, and
    /// theirs waits for a look the bookings answer. Otherwise the store tells the failure its quiet read kept,
    /// and asks nothing while what it holds is fresh.
    private func tellPacks(after bookingsAnswered: Bool) async -> Bool {
        guard bookingsAnswered else { return false }
        return await packs.loadIfStale()
    }
}
