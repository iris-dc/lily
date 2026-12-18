import Foundation
import Testing
@testable import lily

/// A session's page opens on the copy its opener hands it: a card of My sessions, Home's next session, a card
/// of the Coaching pane. That copy was read by the list, in a stay the page does not know, so it may be from
/// before the app's last return. The page's own read comes first: a word given on the opener's copy waits for
/// it while it is out, and repeats it aloud where it failed, and nothing is written until one has answered.
@MainActor
struct SessionPageOpenerCopyTests {
    private let harness = SessionPageHarness()
    private var repository: FakeBookingRepository { harness.repository }
    private var logger: SpyLogger { harness.coaches.logger }

    /// The coach approved while the app was away; the list, fresh by its minute, still calls it a request and
    /// hands that to the page, whose first read fails as the connection comes back. "Cancel request" and its
    /// yes must not call off the session the coach confirmed.
    @Test func aWordOnTheOpenersCopyIsNotSentWhileThePagesFirstReadFails() async {
        let request = harness.seed()
        let viewModel = harness.makeViewModel(for: request)
        repository.stored["session"] = request.approving(at: harness.clock.now)
        repository.lookupError = AppError.network
        await viewModel.loadIfStale()
        #expect(viewModel.booking == request && harness.presentedError == .network, "the premise: the opener's copy stands")

        viewModel.askToCancel()
        await viewModel.confirm(.cancelRequest)

        #expect(repository.cancelledIDs.isEmpty && !viewModel.isWriting, "the session the coach confirmed was called off")
        #expect(repository.lookedUpIDs.count == 2, "the word read the booking again, aloud")
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "session", "not read since the app's return") == 1)

        repository.lookupError = nil
        viewModel.askToCancel()
        await viewModel.confirm(.cancelRequest)
        #expect(repository.cancelledIDs.isEmpty && viewModel.confirmation == .cancelSession, "asked by the session's name")
        await viewModel.confirm(.cancelSession)
        #expect(repository.cancelledIDs == ["session"], "and that word is sent")
    }

    /// The first read is merely slow: the word waits for it and sends no read beside it, and the request that
    /// read shows approved is not cancelled as the request it was asked about.
    @Test func aWordOnTheOpenersCopyWaitsForThePagesFirstReadAndIsNotSentOnWhatItShows() async {
        let request = harness.seed()
        let viewModel = harness.makeViewModel(for: request)
        repository.stored["session"] = request.approving(at: harness.clock.now)
        harness.reads.holdsRequests = true
        let first = Task { await viewModel.loadIfStale() }
        await settle { harness.reads.isHolding }

        viewModel.askToCancel()
        #expect(viewModel.confirmation == .cancelRequest, "the page still shows the request")
        let word = Task { await viewModel.confirm(.cancelRequest) }
        await drain()
        #expect(repository.cancelledIDs.isEmpty && viewModel.isWriting, "nothing is sent on a copy the page has not read")

        harness.reads.releaseRequests()
        await first.value
        await word.value

        #expect(repository.cancelledIDs.isEmpty && viewModel.booking?.status == .approved, "the session stands")
        #expect(repository.lookedUpIDs.count == 1, "the word joined the first read")
        #expect(viewModel.confirmation == .cancelSession && harness.presentedError == nil)
    }

    /// A word given before the view's task ran reads first and, on what still stands, is sent.
    @Test func aWordOnAnOpenersCopyThatStillStandsIsSentOnceThePageHasReadIt() async {
        let session = harness.seed(approved: true)
        let viewModel = harness.makeViewModel(for: session)

        viewModel.askToCancel()
        await viewModel.confirm(.cancelSession)

        #expect(repository.lookedUpIDs.count == 1 && repository.cancelledIDs == ["session"])
        #expect(viewModel.booking?.status == .cancelled && harness.presentedError == nil)
    }
}
