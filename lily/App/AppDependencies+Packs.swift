import Foundation

/// The collaborators of session packs that live for the app's lifetime, held as one value so `AppDependencies`
/// gains a single stored property: the boundary, the caller's packs on each side and the pack writes. They share
/// the coaches' change counter, since a session booked from a pack or cancelled changes what the pack has left,
/// and the store itself is the one `CoachDependencies` built for the booking writer.
struct PackDependencies {
    let repository: any PackRepository
    /// The one source of the caller's packs, the ones they asked for and the ones asked of them as a coach.
    let myPacks: MyPacksStore
    /// Where every screen sends a pack write.
    let writer: any PackWriting

    init(repository: any PackRepository,
         myPacks: MyPacksStore,
         changes: ChangeTracker,
         identity: any IdentityProvider,
         errorCenter: ErrorCenter,
         logger: any Logging) {
        self.repository = repository
        self.myPacks = myPacks
        writer = PackWriter(repository: repository,
                            store: myPacks,
                            changes: changes,
                            identity: identity,
                            errorCenter: errorCenter,
                            logger: logger)
    }

    /// What holds state for the signed-in user; `SessionController` tells it when the session ends.
    var sessionObservers: [any SessionObserver] { [myPacks] }
}

/// What a screen takes from the composition root for session packs: the boundary for its own reads, the store
/// and the writes behind their protocols. The lists reload on `coachChanges`.
extension AppDependencies {
    var packRepository: any PackRepository { packs.repository }
    var myPacks: any PacksStore { packs.myPacks }
    var packWriter: any PackWriting { packs.writer }

    func makePackDependencies() -> PackDependencies {
        PackDependencies(repository: coachRepositories.packs,
                         myPacks: coaches.myPacks,
                         changes: coachChanges,
                         identity: identity,
                         errorCenter: errorCenter,
                         logger: logger)
    }
}
