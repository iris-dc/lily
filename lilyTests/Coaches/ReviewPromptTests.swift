import Foundation
import Testing
@testable import lily

/// The review prompt's rule: once per finished session, once per launch, never over anything else that is
/// presented, and only once the shell is up and the caller's bookings are in. "Rate" and "Write a review" open the
/// same sheet whatever the prompt asked before.
@MainActor
struct ReviewPromptTests {
    private let bookings = SpyBookingsStore()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let snapshots = InMemoryListSnapshotStore()
    private let probe = FakePresentationProbe()
    private let logger = SpyLogger()
    private let sleep = HeldSleep()
    private let first = Booking.reviewable(id: "b-first")
    private let second = Booking.reviewable(id: "b-second")

    init() {
        bookings.bookings = [first, second]
        bookings.hasLoaded = true
    }

    /// One launch of the app: a new prompt over what the device kept.
    private func makePrompt(raisesPrompt: Bool = true) -> ReviewPrompt {
        ReviewPrompt(bookings: bookings,
                     identity: identity,
                     snapshots: snapshots,
                     probe: probe,
                     raisesPrompt: raisesPrompt,
                     logger: logger,
                     sleep: sleep.sleep(for:))
    }

    /// Until the prompt is parked on its wait between two looks.
    private func untilThePromptWaits() async {
        while sleep.held.isEmpty { await Task.yield() }
    }

    @Test func theFirstFinishedSessionIsAskedAboutOnceTheShellIsUp() async {
        let prompt = makePrompt()
        #expect(prompt.candidateID == first.id)

        await prompt.offerWhenFree(shellIsUp: false)
        #expect(prompt.presented == nil, "not under the landing or the interests page")

        await prompt.offerWhenFree(shellIsUp: true)
        #expect(prompt.presented == first)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Review prompt raised", first.id) == 1)
    }

    /// "Not now", a swipe and a posted review all leave the session asked about; the next session waits for the
    /// next launch, and a session asked about is never raised again.
    @Test func itAsksOncePerSessionAndOncePerLaunch() async {
        let prompt = makePrompt()
        await prompt.offerWhenFree(shellIsUp: true)
        prompt.presented = nil
        #expect(prompt.candidateID == nil, "never twice in one launch")
        await prompt.offerWhenFree(shellIsUp: true)
        #expect(prompt.presented == nil)

        let nextLaunch = makePrompt()
        await nextLaunch.offerWhenFree(shellIsUp: true)
        #expect(nextLaunch.presented == second, "the first was asked about on this device")
        nextLaunch.presented = nil

        let third = makePrompt()
        await third.offerWhenFree(shellIsUp: true)
        #expect(third.presented == nil && third.candidateID == nil, "both were asked about")
    }

    @Test func nothingIsAskedBeforeTheBookingsAreInOrOfAGuestOrWhenSwitchedOff() async {
        bookings.hasLoaded = false
        let early = makePrompt()
        await early.offerWhenFree(shellIsUp: true)
        #expect(early.presented == nil)
        bookings.hasLoaded = true

        identity.currentUserID = nil
        let guest = makePrompt()
        await guest.offerWhenFree(shellIsUp: true)
        #expect(guest.presented == nil)
        identity.currentUserID = TestFixtures.user.id

        let mockRun = makePrompt(raisesPrompt: false)
        await mockRun.offerWhenFree(shellIsUp: true)
        #expect(mockRun.presented == nil && mockRun.candidateID == nil)

        bookings.bookings = [Booking.fixture(id: "b-waiting")]
        let nothingFinished = makePrompt()
        await nothingFinished.offerWhenFree(shellIsUp: true)
        #expect(nothingFinished.presented == nil)
    }

    /// Something else is presented: the prompt waits for it to go and then raises the sheet, and the session
    /// counts as asked about only once it was raised.
    @Test func itWaitsForAnotherPresentationToGo() async {
        probe.isPresenting = true
        let prompt = makePrompt()
        let offer = Task { await prompt.offerWhenFree(shellIsUp: true) }
        await untilThePromptWaits()
        #expect(prompt.presented == nil && prompt.candidateID == first.id)

        probe.isPresenting = false
        sleep.release()
        await offer.value
        #expect(prompt.presented == first)
    }

    /// A sheet that stays up outlasts the prompt's patience: nothing is raised, nothing counts as asked, and the
    /// next occasion looks again.
    @Test func itGivesUpAfterAFewLooksAndAsksOnTheNextOccasion() async {
        probe.isPresenting = true
        let prompt = makePrompt()
        let offer = Task { await prompt.offerWhenFree(shellIsUp: true) }
        for look in 1..<AppConfig.Coaches.reviewPromptLooks {
            await untilThePromptWaits()
            #expect(sleep.requested.count == look && sleep.held == [AppConfig.Coaches.reviewPromptWait])
            sleep.release()
        }
        await offer.value
        #expect(prompt.presented == nil && prompt.candidateID == first.id)
        #expect(logger.count(in: .coaches, at: .debug, mentioning: "held back") == 1)

        probe.isPresenting = false
        await prompt.offerWhenFree(shellIsUp: true)
        #expect(prompt.presented == first)
    }

    /// The occasion moved while the prompt waited (the run was cancelled): that run raises nothing.
    @Test func aCancelledWaitRaisesNothing() async {
        probe.isPresenting = true
        let prompt = makePrompt()
        let offer = Task { await prompt.offerWhenFree(shellIsUp: true) }
        await untilThePromptWaits()
        probe.isPresenting = false
        offer.cancel()
        await offer.value
        #expect(prompt.presented == nil && prompt.candidateID == first.id)
    }

    /// The two buttons name their session: the sheet opens whether or not the prompt asked about it, and never
    /// over a review that is already up.
    @Test func rateAndWriteAReviewOpenTheSheetForTheirSession() async {
        let prompt = makePrompt()
        await prompt.offerWhenFree(shellIsUp: true)
        prompt.presented = nil

        prompt.open(first)
        #expect(prompt.presented == first, "asked about before, and still opened on request")
        prompt.open(second)
        #expect(prompt.presented == first, "one review at a time")
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Review of booking", "opened") == 1)
    }

    /// What was asked about is kept per user and goes with the session's snapshots.
    @Test func theAskedSessionsAreTheCallersAndGoWithTheSession() async {
        let prompt = makePrompt()
        await prompt.offerWhenFree(shellIsUp: true)
        let key = ListSnapshotKey(list: AppConfig.Lists.askedReviewsSnapshot, userID: TestFixtures.user.id)
        #expect(snapshots.load([String].self, for: key) == [first.id])

        prompt.sessionDidEnd()
        #expect(prompt.presented == nil)

        identity.currentUserID = "u-other"
        bookings.bookings = [first.replacingUser(TestFixtures.user.id, with: "u-other")]
        let other = makePrompt()
        await other.offerWhenFree(shellIsUp: true)
        #expect(other.presented?.id == first.id, "another caller on this device was never asked")

        identity.currentUserID = TestFixtures.user.id
        bookings.bookings = [first, second]
        snapshots.sessionDidEnd()
        let afterSignOut = makePrompt()
        await afterSignOut.offerWhenFree(shellIsUp: true)
        #expect(afterSignOut.presented == first, "the list was swept with the session")
    }

    /// Only what can still be reviewed is remembered, so the list never outgrows the caller's bookings.
    @Test func theAskedListKeepsOnlyWhatCanStillBeReviewed() async {
        let key = ListSnapshotKey(list: AppConfig.Lists.askedReviewsSnapshot, userID: TestFixtures.user.id)
        snapshots.save(["b-long-gone", second.id], for: key)
        let prompt = makePrompt()
        await prompt.offerWhenFree(shellIsUp: true)
        #expect(prompt.presented == first)
        #expect(snapshots.load([String].self, for: key) == [first.id, second.id])
    }
}
