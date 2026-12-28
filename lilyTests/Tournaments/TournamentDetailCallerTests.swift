import Foundation
import Testing
@testable import lily

/// A detail is the answer to the account that asked for it: one that lands after another account took the phone
/// is neither shown nor kept, so the next caller's first frame never carries the last one's entry or roster.
@MainActor
struct TournamentDetailCallerTests {
    private let harness = TournamentHarness()
    private let destination = TournamentDestination(id: "t", name: "Tuesday Table Tennis")

    private func heldLoad(cache: InMemoryTournamentDetailCache) async -> (TournamentDetailViewModel, Task<Bool, Never>) {
        let entered = Tournament.fixture(visibility: .private, entryCount: 1, myEntryId: "e1")
        harness.repository.details["t"] = .fixture(tournament: entered)
        let viewModel = harness.makeDetailViewModel(for: destination, cache: cache)
        harness.repository.holdsRequests = true
        let load = Task { await viewModel.load() }
        await settle(until: { harness.repository.isHolding })
        return (viewModel, load)
    }

    @Test func anAnswerForAnAccountThatLeftIsNeitherShownNorKept() async {
        let cache = InMemoryTournamentDetailCache(logger: harness.logger)
        let (viewModel, load) = await heldLoad(cache: cache)

        harness.identity.currentUserID = "the-next-account"
        harness.repository.releaseRequests()
        _ = await load.value

        #expect(viewModel.detail == nil && cache.detail(id: "t") == nil)
        #expect(harness.presentedError == nil && harness.recorder.interactions.isEmpty)
    }

    /// A 404 for the account that left says nothing about the next one: the screen is not told the tournament is gone.
    @Test func aRefusalForAnAccountThatLeftIsDropped() async {
        let cache = InMemoryTournamentDetailCache(logger: harness.logger)
        let (viewModel, load) = await heldLoad(cache: cache)

        harness.repository.details["t"] = nil
        harness.identity.currentUserID = "the-next-account"
        harness.repository.releaseRequests()
        _ = await load.value

        #expect(viewModel.state != .notFound && !viewModel.isGone)
    }

    @Test func theAnswerForTheCallerWhoAskedIsShownAndKept() async {
        let cache = InMemoryTournamentDetailCache(logger: harness.logger)
        let (viewModel, load) = await heldLoad(cache: cache)

        harness.repository.releaseRequests()
        _ = await load.value

        #expect(viewModel.detail?.tournament.myEntryId == "e1" && cache.detail(id: "t") != nil)
    }
}
