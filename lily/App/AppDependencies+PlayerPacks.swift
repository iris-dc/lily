import Foundation

/// What the screens of the person who books take from the composition root for session packs.
extension AppDependencies {
    /// The pack requests this device sent for the caller and never saw land, each under its id: kept with the
    /// session's snapshots, so they outlive the sheet, the page and the launch a request was made in, are each
    /// caller's own and go with the session, and are nothing in a mock run.
    var packRequests: any PackRequestKeeping {
        SnapshotPackRequestLedger(snapshots: listSnapshots, identity: identity, packs: myPacks, logger: logger)
    }

    /// "Get a pack" for one pack of a coach's offer, as the coach's page showed them, under the id a request
    /// for the same pack went out with before when nobody saw it land. Once the request went through and its
    /// sheet closed, the caller lands on My sessions, at the tab's root, where the request waits under "My
    /// packs".
    func makePackRequestViewModel(coach: Coach, offer: CoachOffer, pack: OfferPack) -> PackRequestViewModel {
        PackRequestViewModel(coach: coach,
                             offer: offer,
                             pack: pack,
                             requests: packRequests,
                             writer: packWriter,
                             packs: myPacks,
                             logger: logger,
                             onDone: { [navigation] _ in navigation.showCoaches(.mySessions) })
    }

    /// Pull-to-refresh on My sessions: the caller's sessions and packs read again, a failure told once.
    func refreshMySessions() async {
        await MySessionsRefresh(bookings: myBookings, packs: myPacks).run()
    }

    /// "My packs" on My sessions: the caller's packs from the packs store, the close and the withdrawal through
    /// the pack writer, and "Book a session", which reads the pack's coach, from the session's cache where it
    /// holds them, and pushes their schedule on the tab's stack.
    func makeMyPacksViewModel() -> MyPacksViewModel {
        MyPacksViewModel(store: myPacks,
                         writer: packWriter,
                         changes: coachChanges,
                         errorCenter: errorCenter,
                         logger: logger,
                         routes: MyPacksViewModel.Routes(coaches: coachRepository,
                                                         cache: coachCache,
                                                         identity: identity,
                                                         navigation: navigation))
    }
}
