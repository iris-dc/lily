import Foundation
import Testing
@testable import lily

/// What a session's page tells the lists behind it: a booking its first read finds moved since the opener's
/// copy, and one that is gone, each once; never the same booking again, nor what a read finds after a change
/// somebody else recorded.
@MainActor
struct SessionPageNewsTests {
    private let harness = SessionPageHarness()
    private var repository: FakeBookingRepository { harness.repository }
    private var logger: SpyLogger { harness.coaches.logger }
    private var changes: ChangeTracker { harness.coaches.changes }

    /// The coach answered and no notice arrived: the read finds the booking moved, so the lists behind the page
    /// are told, and the page's own task, started again by that change, reads nothing.
    @Test func aReadThatFindsTheBookingMovedTellsTheListsBehindThePage() async {
        let request = harness.seed()
        let viewModel = harness.makeViewModel(for: request)
        repository.stored["session"] = request.approving(at: harness.clock.now)

        await viewModel.loadIfStale()

        #expect(viewModel.booking?.status == .approved && changes.version == 1, "My sessions is owed a read")
        #expect(logger.count(in: .cache, at: .debug, mentioning: "Booking session moved behind its page") == 1)

        await viewModel.loadIfStale()
        #expect(repository.lookedUpIDs.count == 1 && changes.version == 1, "the page's own change costs it no read")
    }

    /// The same booking again is no news: nothing is recorded, so no read leads to another.
    @Test func aReadThatFindsTheSameBookingRecordsNothing() async {
        let viewModel = harness.makeViewModel(for: harness.seed(approved: true))

        await viewModel.loadIfStale()
        #expect(repository.lookedUpIDs.count == 1 && changes.version == 0)

        changes.recordChange()
        await viewModel.loadIfStale()
        #expect(repository.lookedUpIDs.count == 2 && changes.version == 1, "only the change made elsewhere counts")
        #expect(logger.count(in: .cache, at: .debug, mentioning: "moved behind its page") == 0)
    }

    /// A read that follows a change made elsewhere has no news either, whatever it finds: whoever recorded
    /// that change told the lists, and a second change would only have them read twice.
    @Test func aReadThatFollowsAChangeMadeElsewhereRecordsNothing() async {
        let session = harness.seed(approved: true)
        let viewModel = harness.makeViewModel(for: session)
        await viewModel.loadIfStale()
        repository.stored["session"] = session.cancelling(by: .coach)
        changes.recordChange()

        await viewModel.loadIfStale()

        #expect(viewModel.booking?.status == .cancelled && repository.lookedUpIDs.count == 2)
        #expect(changes.version == 1, "the lists were told by the change the read followed")
    }

    /// A change made elsewhere while the read was out is still owed a read, whatever the read itself recorded;
    /// that read finds the same booking and ends it there.
    @Test func aChangeThatArrivesWhileAReadIsOutIsStillOwedARead() async {
        let request = harness.seed()
        let viewModel = harness.makeViewModel(for: request)
        repository.stored["session"] = request.approving(at: harness.clock.now)
        harness.reads.holdsRequests = true
        let load = Task { await viewModel.loadIfStale() }
        await settle { harness.reads.isHolding }

        changes.recordChange()
        harness.reads.releaseRequests()
        await load.value
        #expect(viewModel.booking?.status == .approved && changes.version == 2, "the page tells of what it read")

        await viewModel.loadIfStale()
        #expect(repository.lookedUpIDs.count == 2, "the change made meanwhile is read for")
        await viewModel.loadIfStale()
        #expect(repository.lookedUpIDs.count == 2 && changes.version == 2, "and nothing more follows")
    }

    /// Two reads that both answer that the booking is gone tell the lists once.
    @Test func aBookingFoundGoneTwiceIsToldOnce() async {
        let viewModel = harness.makeViewModel(for: .fixture(id: "gone"))
        harness.reads.holdsRequests = true
        let first = Task { await viewModel.loadIfStale() }
        await settle { harness.reads.isHolding }
        changes.recordChange()
        let second = Task { await viewModel.loadIfStale() }
        await settle { repository.lookedUpIDs.count == 2 }

        harness.reads.releaseRequests()
        await first.value
        await second.value

        #expect(viewModel.phase == .gone && changes.version == 2, "one change beside the one made elsewhere")
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Booking gone is gone") == 1)
    }
}
