import Foundation
import Testing
@testable import lily

/// When the interests page is due: once, for an account that registered on this device, and only when the shell is not
/// in use (a registration on the landing, on the backend's answer; the first frame of a later launch, on what the
/// device kept). An account that existed is never asked.
@MainActor
struct InterestsPromptTests {
    private let repository = FakeProfileRepository()
    private let identity = FakeIdentityProvider()
    private let logger = SpyLogger()
    private let snapshots = InMemoryListSnapshotStore()
    private let sleep = HeldSleep()
    private let profileKey = ListSnapshotKey(list: AppConfig.Lists.profileSnapshot, userID: TestFixtures.user.id)
    private let pendingKey = ListSnapshotKey(list: AppConfig.Interests.pendingSnapshot, userID: TestFixtures.user.id)

    private var isPendingOnTheDevice: Bool { snapshots.load(Bool.self, for: pendingKey) ?? false }

    private func makeStore() -> ProfileStore {
        ProfileStore(repository: repository, identity: identity, snapshots: snapshots, logger: logger)
    }

    /// Built signed out, as at a launch on the landing.
    private func makePrompt() -> InterestsPrompt {
        InterestsPrompt(profile: makeStore(), identity: identity, snapshots: snapshots, logger: logger) { [sleep] in
            try await sleep.sleep(for: $0)
        }
    }

    /// Built with the user already signed in, as at a launch into a cached session.
    private func makePromptAtLaunch() -> InterestsPrompt {
        identity.currentUserID = TestFixtures.user.id
        return makePrompt()
    }

    /// The sign-in that completes a registration, as the session controller tells it: the state changed, then the
    /// observers hear of it.
    private func register(_ prompt: InterestsPrompt, overShell: Bool = false) {
        identity.currentUserID = TestFixtures.user.id
        prompt.sessionDidSignIn(overShell: overShell, isNewAccount: true)
    }

    @Test func aRegistrationOnTheLandingHoldsItUntilTheBackendSaysNeverAnswered() async {
        repository.holdsRequests = true
        let prompt = makePrompt()
        register(prompt)
        await settle(until: { repository.profileCallCount == 1 })
        #expect(prompt.holdsLanding && prompt.coversShell && !prompt.isDue, "the landing stays while the read is out")

        repository.releaseRequests()
        await prompt.refresh()

        #expect(prompt.isDue && !prompt.holdsLanding && repository.profileCallCount == 1)
        #expect(sleep.requested == [AppConfig.Interests.entryCheckDeadline])
        #expect(logger.count(in: .auth, at: .info, mentioning: "Interests never answered", TestFixtures.user.id) == 1)
    }

    /// An account that existed signs in: nothing is held, raised, read or kept, on the landing or inside the shell,
    /// and no later launch asks either, whatever its profile says.
    @Test(arguments: [false, true])
    func anAccountThatExistedIsNeverAsked(overShell: Bool) async {
        let prompt = makePrompt()
        identity.currentUserID = TestFixtures.user.id
        prompt.sessionDidSignIn(overShell: overShell, isNewAccount: false)
        #expect(!prompt.coversShell)

        await prompt.refresh()
        await drain()
        #expect(!prompt.coversShell && repository.profileCallCount == 0 && !isPendingOnTheDevice)

        snapshots.save(Profile.fixture(), for: profileKey)
        let next = makePromptAtLaunch()
        await next.refresh()
        await drain()
        #expect(!next.coversShell && repository.profileCallCount == 0, "a profile without an answer asks nothing")
    }

    /// The answer none is an answer: a new account whose profile already holds one goes straight to the shell.
    @Test(arguments: [[EventType](), [.padel, .football]])
    func aNewAccountThatAnsweredGoesStraightToTheShell(interests: [EventType]) async {
        repository.profileResult = .success(.fixture(interests: interests))
        let prompt = makePrompt()
        register(prompt)

        await prompt.refresh()

        #expect(!prompt.isDue && !prompt.coversShell && repository.profileCallCount == 1)
        #expect(!isPendingOnTheDevice && !makePromptAtLaunch().isDue, "nothing is left for the next launch")
    }

    /// A read slower than the deadline lets the user into the shell unasked; the account stays to be asked.
    @Test func aCheckThatOutlastsItsDeadlineAsksNothingNowAndTheNextLaunchAsks() async {
        repository.holdsRequests = true
        let prompt = makePrompt()
        register(prompt)
        await settle(until: { repository.profileCallCount == 1 && !sleep.held.isEmpty })

        sleep.release()
        await prompt.refresh()
        #expect(!prompt.holdsLanding && !prompt.isDue)
        #expect(logger.count(in: .auth, at: .warning, mentioning: "outlasted its deadline", TestFixtures.user.id) == 1)

        repository.releaseRequests()
        await settle(until: { snapshots.load(Profile.self, for: profileKey) != nil })
        #expect(!prompt.isDue, "the shell is in use by now")
        #expect(makePromptAtLaunch().isDue, "the next launch asks on its first frame")
    }

    /// A read that fails asks nothing now, since the page could not save either; the next launch asks.
    @Test func aFailedCheckAsksNothingNowAndTheNextLaunchAsks() async {
        repository.profileResult = .failure(AppError.network)
        let prompt = makePrompt()
        register(prompt)

        await prompt.refresh()

        #expect(!prompt.isDue && !prompt.holdsLanding)
        #expect(makePromptAtLaunch().isDue)
    }

    /// A guest who registers inside the shell is in the middle of something: nothing is raised over it or read, and
    /// the next launch asks on its first frame.
    @Test func aRegistrationInsideTheShellIsNeverInterruptedAndTheNextLaunchAsks() async {
        let prompt = makePrompt()
        register(prompt, overShell: true)
        #expect(!prompt.holdsLanding)

        await prompt.refresh()
        await drain()
        #expect(!prompt.isDue && repository.profileCallCount == 0)
        #expect(logger.count(in: .auth, at: .info, mentioning: "registered inside the app", TestFixtures.user.id) == 1)

        let next = makePromptAtLaunch()
        #expect(next.isDue && !next.holdsLanding)
        #expect(logger.count(in: .auth, at: .info, mentioning: "Interests not asked yet", TestFixtures.user.id) == 1)
    }

    /// The first-frame page is on the device's word; the backend's answer takes it away when the account answered
    /// elsewhere meanwhile, and a read that fails leaves it up.
    @Test func aFirstFramePageIsConfirmedOrDroppedByTheBackend() async {
        snapshots.save(true, for: pendingKey)
        repository.profileResult = .failure(AppError.network)
        let prompt = makePromptAtLaunch()
        #expect(prompt.isDue)

        await prompt.refresh()
        await settle(until: { repository.profileCallCount == 1 })
        await drain()
        #expect(prompt.isDue, "a failed read leaves the page up")

        repository.profileResult = .success(.fixture(interests: [.padel]))
        await prompt.refresh()
        await settle(until: { !prompt.isDue })
        #expect(repository.profileCallCount == 2)
    }

    /// An answer kept on the device from the last launch settles it without a request, and for good.
    @Test func anAnswerOnTheDeviceCostsNoRequest() async {
        snapshots.save(true, for: pendingKey)
        snapshots.save(Profile.fixture(interests: []), for: profileKey)
        let prompt = makePromptAtLaunch()

        await prompt.refresh()
        await drain()

        #expect(!prompt.isDue && repository.profileCallCount == 0 && !isPendingOnTheDevice)
    }

    /// An answer saved anywhere takes the page away: the editor on Profile writes through the same store.
    @Test func anAnswerSavedElsewhereTakesThePageAway() async throws {
        let store = makeStore()
        let prompt = InterestsPrompt(profile: store, identity: identity, snapshots: snapshots, logger: logger)
        register(prompt)
        await prompt.refresh()
        #expect(prompt.isDue)

        _ = try await store.updateInterests(to: [.padel])

        #expect(!prompt.isDue)
    }

    @Test func aGuestIsNeverAskedAndCostsNoRequest() async {
        let prompt = makePrompt()

        await prompt.refresh()
        await drain()

        #expect(!prompt.coversShell && repository.profileCallCount == 0)
    }

    /// Closing the page is final, whatever became of the write: no later launch asks, though the profile still holds
    /// no answer.
    @Test func closingThePageIsFinal() async {
        let prompt = makePrompt()
        register(prompt)
        await prompt.refresh()
        #expect(prompt.isDue && isPendingOnTheDevice)

        prompt.settle()
        prompt.settle()
        await prompt.refresh()
        #expect(!prompt.isDue && !isPendingOnTheDevice)
        #expect(logger.count(in: .auth, at: .debug, mentioning: "Interests page closed") == 1)

        #expect(snapshots.load(Profile.self, for: profileKey)?.interests == nil)
        #expect(!makePromptAtLaunch().isDue, "a skip is not asked again")
    }

    /// A sign-out while the check is out lets the landing go at once, and the late answer raises nothing.
    @Test func aSignOutDuringTheCheckDropsItsAnswer() async {
        repository.holdsRequests = true
        let prompt = makePrompt()
        register(prompt)
        await settle(until: { repository.profileCallCount == 1 })

        prompt.sessionDidEnd()
        identity.currentUserID = nil
        #expect(!prompt.holdsLanding)
        repository.releaseRequests()
        await settle(until: { logger.count(in: .cache, at: .debug, mentioning: "Interests check for an ended session") == 1 })

        #expect(!prompt.coversShell)
    }

    @Test func aSignOutTakesThePageAway() async {
        let prompt = makePrompt()
        register(prompt)
        await prompt.refresh()
        #expect(prompt.isDue)

        prompt.sessionDidEnd()

        #expect(!prompt.coversShell)
    }
}
