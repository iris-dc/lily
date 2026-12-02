import Foundation
import Observation

/// Whether the interests page is due: once, for an account that registered on this device, and only at a moment the
/// shell is not in use, since the page empties the tabs under it. An account that existed and signs in is never asked;
/// its card on Profile is how it says what it is into. There are two such moments. A registration on the landing: the
/// landing stays up (`holdsLanding`) while the profile is read, for at most `AppConfig.Interests.entryCheckDeadline`,
/// and the page follows when the backend says never answered. A launch into the session of an account that registered
/// here and has not closed the page yet (it registered as a guest inside the shell, its check outlasted the deadline,
/// or the app went before an answer): the page is the first frame. That such an account is still to be asked is kept
/// with the session's snapshots, a hint: lost, the account is not asked. The page goes as soon as the profile holds an
/// answer, wherever it was saved, and closing it is final, whether or not a skip's write landed.
@Observable
final class InterestsPrompt: SessionObserver {
    /// A user who just registered on the landing has not been shown the shell yet: their check is out.
    private(set) var holdsLanding = false
    /// The page was raised and has not been closed.
    private var isAsking = false
    /// The check a registration on the landing started; a run that comes meanwhile waits for its answer.
    private var entryCheck: Task<Void, Never>?
    /// Counts registrations and session ends, so a check that outlived its session decides nothing.
    private var entryGeneration = 0

    private let profile: ProfileStore
    private let identity: any IdentityProvider
    private let snapshots: any ListSnapshotStore
    private let logger: any Logging
    private let sleep: Sleep

    init(profile: ProfileStore,
         identity: any IdentityProvider,
         snapshots: any ListSnapshotStore,
         logger: any Logging,
         sleep: @escaping Sleep = systemSleep) {
        self.profile = profile
        self.identity = identity
        self.snapshots = snapshots
        self.logger = logger
        self.sleep = sleep
        guard let userID = identity.currentUserID, isPending(userID) else { return }
        guard profile.interests == nil else {
            setPending(false, for: userID)
            return
        }
        isAsking = true
        logger.info(.auth, "Interests not asked yet of user \(userID), registered on this device; asking at launch")
    }

    var isDue: Bool { isAsking && profile.interests == nil }

    /// The shell is out of reach: under the page, or not yet shown to a user who just registered on the landing.
    var coversShell: Bool { isDue || holdsLanding }

    func sessionDidSignIn(overShell: Bool, isNewAccount: Bool) {
        guard isNewAccount, let userID = identity.currentUserID else { return }
        setPending(true, for: userID)
        guard !overShell else {
            logger.info(.auth, "User \(userID) registered inside the app; the next launch asks the interests")
            return
        }
        holdsLanding = true
        entryGeneration += 1
        let generation = entryGeneration
        entryCheck = Task { await check(userID, generation: generation) }
    }

    /// Run by the shell's sync before anything loads. A registration's check is waited for, so the run sees its answer
    /// and holds what must not land on the page. A first-frame page is on the device's word: the profile is read
    /// alongside the run, which confirms or drops it.
    func refresh() async {
        await entryCheck?.value
        guard isAsking, !profile.isLoaded else { return }
        Task { await profile.loadIfNeeded() }
    }

    /// The page closed.
    func settle() {
        guard isAsking else { return }
        isAsking = false
        if let userID = identity.currentUserID {
            setPending(false, for: userID)
        }
        logger.debug(.auth, "Interests page closed")
    }

    /// What is kept on the device goes with the session's snapshots, which their store sweeps.
    func sessionDidEnd() {
        isAsking = false
        holdsLanding = false
        entryCheck = nil
        entryGeneration += 1
    }

    /// The one check of a registration on the landing: the profile read, waited for at most the deadline, then the
    /// page or the shell. A read that fails or outlasts the deadline asks nothing now, since the page could not save
    /// either; the account stays to be asked, and the read itself goes on.
    private func check(_ userID: String, generation: Int) async {
        do {
            try await Deadline.within(AppConfig.Interests.entryCheckDeadline, sleep: sleep) { [profile] in
                await profile.loadIfNeeded()
            }
        } catch {
            logger.warning(.auth, "Interests check for user \(userID) outlasted its deadline; the next launch asks")
        }
        guard generation == entryGeneration else {
            logger.debug(.cache, "Interests check for an ended session dropped")
            return
        }
        holdsLanding = false
        entryCheck = nil
        guard profile.isLoaded else { return }
        guard profile.interests == nil else {
            setPending(false, for: userID)
            return
        }
        isAsking = true
        logger.info(.auth, "Interests never answered by user \(userID), who just registered; asking")
    }

    private func isPending(_ userID: String) -> Bool {
        snapshots.load(Bool.self, for: pendingKey(for: userID)) ?? false
    }

    private func setPending(_ isPending: Bool, for userID: String) {
        snapshots.save(isPending, for: pendingKey(for: userID))
    }

    private func pendingKey(for userID: String) -> ListSnapshotKey {
        ListSnapshotKey(list: AppConfig.Interests.pendingSnapshot, userID: userID)
    }
}
