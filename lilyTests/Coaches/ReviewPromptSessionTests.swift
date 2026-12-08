import Foundation
import Testing
@testable import lily

/// The prompt's once-only rule belongs to the signed-in session, not to the process: whoever signs in next is asked
/// about their own sessions, and a session that ends later in the same launch is a new occasion.
@MainActor
struct ReviewPromptSessionTests {
    private let bookings = SpyBookingsStore()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let snapshots = InMemoryListSnapshotStore()
    private let probe = FakePresentationProbe()
    private let logger = SpyLogger()
    private let first = Booking.reviewable(id: "b-first")
    private let second = Booking.reviewable(id: "b-second")

    init() {
        bookings.bookings = [first]
        bookings.hasLoaded = true
    }

    private func makePrompt() -> ReviewPrompt {
        ReviewPrompt(bookings: bookings, identity: identity, snapshots: snapshots, probe: probe, logger: logger)
    }

    @Test func aSecondAccountInTheSameLaunchIsAskedAboutItsOwnSession() async {
        let prompt = makePrompt()
        await prompt.offerWhenFree(shellIsUp: true)
        #expect(prompt.presented == first)

        prompt.sessionDidEnd()
        identity.currentUserID = "someone-else"
        let theirs = Booking.reviewable(id: "b-theirs")
        bookings.bookings = [theirs]
        #expect(prompt.candidateID == theirs.id)
        await prompt.offerWhenFree(shellIsUp: true)

        #expect(prompt.presented == theirs)
    }

    /// Asked about Monday's session and never killed: Wednesday's session is asked about once it has ended.
    @Test func aSessionThatEndedSinceThePromptIsAskedAboutInTheSameLaunch() async {
        let prompt = makePrompt()
        await prompt.offerWhenFree(shellIsUp: true)
        prompt.presented = nil
        #expect(prompt.candidateID == nil, "nothing new to ask about")

        bookings.bookings = [first, second]
        #expect(prompt.candidateID == second.id)
        await prompt.offerWhenFree(shellIsUp: true)

        #expect(prompt.presented == second)
    }

    /// The sessions that were already waiting when the prompt came up are not asked about one after the other.
    @Test func theSessionsThatWereWaitingAreNotAskedAboutInARow() async {
        bookings.bookings = [first, second]
        let prompt = makePrompt()
        await prompt.offerWhenFree(shellIsUp: true)
        #expect(prompt.presented == first)
        prompt.presented = nil

        #expect(prompt.candidateID == nil)
        await prompt.offerWhenFree(shellIsUp: true)
        #expect(prompt.presented == nil)

        let nextLaunch = makePrompt()
        #expect(nextLaunch.candidateID == second.id, "the one that waited is asked about on the next launch")
    }

    /// "Rate" and "Write a review" show the same sheet, so a session opened by hand was asked about: closing the
    /// sheet brings no prompt after it, for that session or for the ones that waited beside it.
    @Test func aSessionOpenedByHandIsNotAskedAboutAgain() async {
        bookings.bookings = [first, second]
        let prompt = makePrompt()
        prompt.open(first)
        prompt.presented = nil

        #expect(prompt.candidateID == nil, "seen and closed: the prompt has nothing to ask")
        await prompt.offerWhenFree(shellIsUp: true)
        #expect(prompt.presented == nil)

        let nextLaunch = makePrompt()
        #expect(nextLaunch.candidateID == second.id, "the one opened by hand stays asked about on this device")
    }

    /// The prompt asked about one session and the caller rated another by hand: both were asked about.
    @Test func aSessionOpenedByHandAfterThePromptStaysAskedAbout() async {
        bookings.bookings = [first, second]
        let prompt = makePrompt()
        await prompt.offerWhenFree(shellIsUp: true)
        prompt.presented = nil
        prompt.open(second)
        prompt.presented = nil

        let key = ListSnapshotKey(list: AppConfig.Lists.askedReviewsSnapshot, userID: TestFixtures.user.id)
        #expect(snapshots.load([String].self, for: key) == [first.id, second.id])
        #expect(makePrompt().candidateID == nil, "the next launch has nobody left to ask about")
    }
}
