import Foundation
import Testing
@testable import lily

/// When the detail on screen is read again without a live event: a room event reaches it only through a room the
/// app holds subscribed, and none is replayed after the app was away.
@MainActor
struct TournamentDetailFreshnessTests {
    private let harness = TournamentHarness()
    private let destination = TournamentDestination(id: "t", name: "Kickers Cup")
    private let later = TournamentDetail.fixture(tournament: .fixture(id: "t", entryCount: 5))

    private var reads: Int { harness.repository.fetchedIDs.count }

    /// The detail read once, and the backend holding a later one from then on.
    private func loaded() async -> TournamentDetailViewModel {
        harness.repository.details["t"] = .fixture(tournament: .fixture(id: "t"))
        let viewModel = harness.makeDetailViewModel(for: destination)
        await viewModel.loadIfNeeded()
        harness.repository.details["t"] = later
        return viewModel
    }

    @Test func aReturnFromTheBackgroundReadsTheDetailAgainOnce() async {
        let viewModel = await loaded()
        await viewModel.loadIfNeeded()
        #expect(reads == 1, "the same stay, nothing recorded, read a moment ago")

        harness.stay += 1
        await viewModel.loadIfNeeded()
        #expect(reads == 2 && viewModel.detail == later)
        #expect(harness.logs(.debug).mentioning("Tournament t is read again", "last return").count == 1)

        await viewModel.loadIfNeeded()
        #expect(reads == 2, "one read for the return")
    }

    @Test func aCopyOlderThanTheListsTTLIsReadWhenTheScreenAsksAgain() async {
        let viewModel = await loaded()
        harness.moment += AppConfig.Lists.staleAfter - 1
        await viewModel.loadIfNeeded()
        #expect(reads == 1)

        harness.moment += 1
        await viewModel.loadIfNeeded()
        #expect(reads == 2 && viewModel.detail == later)
        #expect(harness.logs(.debug).mentioning("Tournament t is read again", "older than TTL").count == 1)

        harness.moment += AppConfig.Lists.staleAfter - 1
        await viewModel.loadIfNeeded()
        #expect(reads == 2, "the age counts from the last read")
    }

    /// An own write's answer is the detail as the backend holds it now, and a pull is a read like any other.
    @Test func anOwnWritesAnswerAndAPullAreCurrentForTheirMoment() async {
        let viewModel = await loaded()
        harness.stay += 1
        harness.moment += 2 * AppConfig.Lists.staleAfter
        viewModel.accept(later)
        await viewModel.loadIfNeeded()
        #expect(reads == 1, "the answer of a write made after the return is no older than it")

        harness.stay += 1
        harness.moment += 2 * AppConfig.Lists.staleAfter
        await viewModel.load()
        await viewModel.loadIfNeeded()
        #expect(reads == 2, "the pull was the read")
    }

    /// One popup for an occasion: the next appearance of the same stay does not ask again while the attempt is young.
    @Test func aRereadThatFailedIsReportedOnceAndAskedAgainOnTheNextOccasion() async {
        let viewModel = await loaded()
        harness.stay += 1
        harness.repository.detailError = AppError.network

        await viewModel.loadIfNeeded()
        await viewModel.loadIfNeeded()
        #expect(reads == 2 && harness.presentedError == .network)
        #expect(viewModel.detail?.tournament.entryCount == 2, "the detail on screen stays")

        harness.repository.detailError = nil
        harness.moment += AppConfig.Lists.staleAfter
        await viewModel.loadIfNeeded()
        #expect(reads == 3 && viewModel.detail == later)
    }

    /// The keyed task is cancelled when the scene leaves the front or a page covers the detail: a read that
    /// settled nothing is owed still.
    @Test func aRereadCancelledMidFlightIsOwedOnTheNextOccasion() async {
        let viewModel = await loaded()
        harness.stay += 1
        harness.repository.holdsRequests = true
        let reread = Task { await viewModel.loadIfNeeded() }
        await settle(until: { reads == 2 })

        reread.cancel()
        harness.repository.releaseRequests()
        await reread.value
        await viewModel.loadIfNeeded()

        #expect(reads == 3 && viewModel.detail == later && harness.presentedError == nil)
    }

    /// Two occasions at once (the app is back and the reader opens a match) are one read.
    @Test func anOccasionWhileItsReadIsOutAsksNothingMore() async {
        let viewModel = await loaded()
        harness.stay += 1
        harness.repository.holdsRequests = true
        let first = Task { await viewModel.loadIfNeeded() }
        await settle(until: { reads == 2 })

        await viewModel.loadIfNeeded()
        harness.repository.releaseRequests()
        await first.value

        #expect(reads == 2 && viewModel.detail == later)
    }
}
