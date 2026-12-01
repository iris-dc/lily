import Foundation
import Observation

/// Whether the interests page is due: once per account, for a signed-in user whose profile has never said what they
/// are into, and only at a moment the shell is not in use, since the page empties the tabs under it. There are two
/// such moments. A launch into a cached session whose profile, as kept on the device, has no answer: the page is the
/// first frame. A sign-in on the landing: the landing stays up (`holdsLanding`) while the profile is read, for at most
/// `AppConfig.Interests.entryCheckDeadline`, and the page follows when the backend says never asked. A guest who signs
/// in inside the shell, and a session the pool restored, are never interrupted: their profile is read alongside, so
/// the next launch asks. The page goes as soon as the profile holds an answer, wherever it was saved, and closing it
/// settles the session: a skip whose write was lost is asked again on the next launch, never twice in one.
@Observable
final class InterestsPrompt: SessionObserver {
    /// A user who just signed in on the landing has not been shown the shell yet: their check is out.
    private(set) var holdsLanding = false
    /// The page was raised and has not been closed.
    private var isAsking = false
    /// The user the page was closed for in this session.
    private var settledUserID: String?
    /// The check a sign-in on the landing started; a run that comes meanwhile waits for its answer.
    private var entryCheck: Task<Void, Never>?
    /// Counts sign-ins and session ends, so a check that outlived its session decides nothing.
    private var entryGeneration = 0

    private let profile: ProfileStore
    private let identity: any IdentityProvider
    private let logger: any Logging
    private let sleep: Sleep

    init(profile: ProfileStore,
         identity: any IdentityProvider,
         logger: any Logging,
         sleep: @escaping Sleep = systemSleep) {
        self.profile = profile
        self.identity = identity
        self.logger = logger
        self.sleep = sleep
        guard let userID = identity.currentUserID, profile.profile != nil, profile.interests == nil else { return }
        isAsking = true
        logger.info(.auth, "Interests unanswered on the device for user \(userID); asking at launch")
    }

    var isDue: Bool { isAsking && profile.interests == nil }

    /// The shell is out of reach: under the page, or not yet shown to a user who just signed in on the landing.
    var coversShell: Bool { isDue || holdsLanding }

    func sessionDidSignIn(overShell: Bool) {
        guard !overShell, let userID = identity.currentUserID else { return }
        holdsLanding = true
        entryGeneration += 1
        let generation = entryGeneration
        entryCheck = Task { await check(userID, generation: generation) }
    }

    /// Run by the shell's sync before anything loads. A sign-in's check is waited for, so the run sees its answer and
    /// holds what must not land on the page. Otherwise the profile is read alongside the run while no answer is known:
    /// that confirms or drops a first-frame page, and tells the next launch about an account not asked in this one.
    func refresh() async {
        await entryCheck?.value
        guard identity.currentUserID != nil, profile.interests == nil, !profile.isLoaded else { return }
        Task { await profile.loadIfNeeded() }
    }

    /// The page closed.
    func settle() {
        guard isAsking else { return }
        isAsking = false
        settledUserID = identity.currentUserID
        logger.debug(.auth, "Interests page closed")
    }

    func sessionDidEnd() {
        isAsking = false
        holdsLanding = false
        settledUserID = nil
        entryCheck = nil
        entryGeneration += 1
    }

    /// The one check of a sign-in on the landing: the profile read, waited for at most the deadline, then the page or
    /// the shell. A read that fails or outlasts the deadline asks nothing, since the page could not save either; the
    /// read itself goes on, so the next launch knows.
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
        guard profile.isLoaded, profile.interests == nil, settledUserID != userID else { return }
        isAsking = true
        logger.info(.auth, "Interests never answered by user \(userID); asking")
    }
}
