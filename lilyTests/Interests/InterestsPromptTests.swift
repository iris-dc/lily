import Foundation
import Testing
@testable import lily

/// When the interests page is due: once per account that was never asked, and only when the shell is not in use (a
/// sign-in on the landing, on the backend's answer; the first frame of a launch, on the device's).
@MainActor
struct InterestsPromptTests {
    private let repository = FakeProfileRepository()
    private let identity = FakeIdentityProvider()
    private let logger = SpyLogger()
    private let snapshots = InMemoryListSnapshotStore()
    private let sleep = HeldSleep()
    private let snapshotKey = ListSnapshotKey(list: AppConfig.Lists.profileSnapshot, userID: TestFixtures.user.id)

    /// Built signed out, as at a launch on the landing.
    private func makePrompt() -> InterestsPrompt {
        let store = ProfileStore(repository: repository, identity: identity, snapshots: snapshots, logger: logger)
        return InterestsPrompt(profile: store, identity: identity, logger: logger) { [sleep] in try await sleep.sleep(for: $0) }
    }

    /// Built with the user already signed in, as at a launch into a cached session.
    private func makePromptAtLaunch() -> InterestsPrompt {
        identity.currentUserID = TestFixtures.user.id
        return makePrompt()
    }

    /// The sign-in as the session controller tells it: the state changed, then the observers hear of it.
    private func signIn(_ prompt: InterestsPrompt, overShell: Bool = false) {
        identity.currentUserID = TestFixtures.user.id
        prompt.sessionDidSignIn(overShell: overShell)
    }

    @Test func aSignInOnTheLandingHoldsItUntilTheBackendSaysNeverAsked() async {
        repository.holdsRequests = true
        let prompt = makePrompt()
        signIn(prompt)
        await settle(until: { repository.profileCallCount == 1 })
        #expect(prompt.holdsLanding && prompt.coversShell && !prompt.isDue, "the landing stays while the read is out")

        repository.releaseRequests()
        await prompt.refresh()

        #expect(prompt.isDue && !prompt.holdsLanding && repository.profileCallCount == 1)
        #expect(sleep.requested == [AppConfig.Interests.entryCheckDeadline])
        #expect(logger.count(in: .auth, at: .info, mentioning: "Interests never answered", TestFixtures.user.id) == 1)
    }

    /// The answer none is an answer: a user who skipped is not asked again.
    @Test(arguments: [[EventType](), [.padel, .football]])
    func anAccountThatAnsweredGoesStraightToTheShell(interests: [EventType]) async {
        repository.profileResult = .success(.fixture(interests: interests))
        let prompt = makePrompt()
        signIn(prompt)

        await prompt.refresh()

        #expect(!prompt.isDue && !prompt.coversShell && repository.profileCallCount == 1)
    }

    /// A read slower than the deadline lets the user into the shell unasked; it goes on, so the next launch knows.
    @Test func aCheckThatOutlastsItsDeadlineAsksNothingAndKeepsReading() async {
        repository.holdsRequests = true
        let prompt = makePrompt()
        signIn(prompt)
        await settle(until: { repository.profileCallCount == 1 && !sleep.held.isEmpty })

        sleep.release()
        await prompt.refresh()
        #expect(!prompt.holdsLanding && !prompt.isDue)
        #expect(logger.count(in: .auth, at: .warning, mentioning: "outlasted its deadline", TestFixtures.user.id) == 1)

        repository.releaseRequests()
        await settle(until: { snapshots.load(Profile.self, for: snapshotKey) != nil })
        #expect(!prompt.isDue, "the shell is in use by now")
        #expect(makePromptAtLaunch().isDue, "the next launch asks on its first frame")
    }

    /// A read that fails asks nothing: the page could not save either.
    @Test func aFailedCheckAsksNothing() async {
        repository.profileResult = .failure(AppError.network)
        let prompt = makePrompt()
        signIn(prompt)

        await prompt.refresh()

        #expect(!prompt.isDue && !prompt.holdsLanding)
    }

    /// A guest who signs in inside the shell is in the middle of something: nothing is raised over it, the profile is
    /// read alongside, and the next launch asks.
    @Test func aSignInInsideTheShellIsNeverInterrupted() async {
        let prompt = makePrompt()
        signIn(prompt, overShell: true)
        #expect(!prompt.holdsLanding)

        await prompt.refresh()
        await settle(until: { snapshots.load(Profile.self, for: snapshotKey) != nil })

        #expect(!prompt.isDue && repository.profileCallCount == 1)
        #expect(makePromptAtLaunch().isDue)
    }

    /// The user the app launched signed in as: with nothing on the device the run only reads the profile, and the
    /// launch after that asks on the first frame.
    @Test func aLaunchUserIsAskedOnTheFirstFrameOnceTheDeviceKnows() async {
        let first = makePromptAtLaunch()
        #expect(!first.isDue)
        await first.refresh()
        await settle(until: { snapshots.load(Profile.self, for: snapshotKey) != nil })
        #expect(!first.isDue && repository.profileCallCount == 1)

        let next = makePromptAtLaunch()
        #expect(next.isDue && !next.holdsLanding, "the profile kept on the device says never asked")
        #expect(logger.count(in: .auth, at: .info, mentioning: "Interests unanswered on the device") == 1)
    }

    /// The first-frame page is on the device's word; the backend's answer takes it away when the account answered
    /// elsewhere meanwhile, and a read that fails leaves it up.
    @Test func aFirstFramePageIsConfirmedOrDroppedByTheBackend() async {
        snapshots.save(Profile.fixture(), for: snapshotKey)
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

    /// An answer kept on the device from the last launch settles it without a request.
    @Test func anAnswerOnTheDeviceCostsNoRequest() async {
        snapshots.save(Profile.fixture(interests: []), for: snapshotKey)
        let prompt = makePromptAtLaunch()

        await prompt.refresh()
        await drain()

        #expect(!prompt.isDue && repository.profileCallCount == 0)
    }

    /// An answer saved anywhere takes the page away: the editor on Profile writes through the same store.
    @Test func anAnswerSavedElsewhereTakesThePageAway() async throws {
        let store = ProfileStore(repository: repository, identity: identity, snapshots: snapshots, logger: logger)
        let prompt = InterestsPrompt(profile: store, identity: identity, logger: logger)
        signIn(prompt)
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

    /// Closing the page settles it for the session, whatever became of the write; the next sign-in asks again.
    @Test func closingThePageSettlesItUntilTheSessionEnds() async {
        let prompt = makePrompt()
        signIn(prompt)
        await prompt.refresh()
        #expect(prompt.isDue)

        prompt.settle()
        prompt.settle()
        await prompt.refresh()
        #expect(!prompt.isDue, "never twice in one session")
        #expect(logger.count(in: .auth, at: .debug, mentioning: "Interests page closed") == 1)

        prompt.sessionDidEnd()
        identity.currentUserID = nil
        signIn(prompt)
        await prompt.refresh()
        #expect(prompt.isDue, "the next sign-in of an account still unanswered is asked")
    }

    /// A sign-out while the check is out lets the landing go at once, and the late answer raises nothing.
    @Test func aSignOutDuringTheCheckDropsItsAnswer() async {
        repository.holdsRequests = true
        let prompt = makePrompt()
        signIn(prompt)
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
        signIn(prompt)
        await prompt.refresh()
        #expect(prompt.isDue)

        prompt.sessionDidEnd()

        #expect(!prompt.coversShell)
    }
}
