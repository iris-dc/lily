import Foundation
import Testing
@testable import lily

/// What the inbox screen shows for a load (`InboxViewModel.listState`), which its fades are keyed by: the wait before
/// the first answer, the cards whenever some are drawn, else the empty or the failed state.
@MainActor
struct InboxListStateTests {
    private let harness = GroupHarness()
    private let invite = InboxItem.invite(id: "i1", groupID: "g3")
    private let reminder = InboxItem.reminder(id: "i0", eventID: "e")

    /// The wait comes before the empty state: a screen whose task has yet to start the load is not "empty".
    @Test func aNeverLoadedInboxWaitsFirst() async {
        harness.inboxRepository.pages = [.fixture([])]
        let viewModel = harness.makeInboxViewModel()

        #expect(viewModel.isInitialLoad && harness.inboxRepository.pageRequests.isEmpty, "before the view's task asked")
        #expect(viewModel.listState == .loading)
        await viewModel.appear()

        #expect(!viewModel.isInitialLoad && viewModel.rows.isEmpty, "the empty state is earned by an answer")
        #expect(viewModel.listState == .empty)
    }

    @Test func aFailingFirstLoadShowsTheFailureNotTheWait() async {
        harness.inboxRepository.pageError = AppError.inboxUnavailable
        let viewModel = harness.makeInboxViewModel()

        await viewModel.appear()

        #expect(!viewModel.isInitialLoad && viewModel.loadFailed && harness.presentedError == .inboxUnavailable)
        #expect(viewModel.listState == .failed)
    }

    /// The cards are content whatever a later load does.
    @Test func theListStateFollowsTheCardsOnScreen() async {
        let viewModel = await harness.openInbox([reminder, invite])
        #expect(viewModel.listState == .content)

        harness.inboxRepository.pageError = AppError.inboxUnavailable
        await viewModel.refresh()

        #expect(viewModel.loadFailed && viewModel.listState == .content, "a failed reload keeps the cards")
    }

    /// Emptiness is judged on the rows: an item of a kind this build cannot draw is no card.
    @Test func anInboxOfNothingThisBuildCanDrawIsEmpty() async {
        let viewModel = await harness.openInbox([.unknown()])

        #expect(harness.inbox.items.count == 1 && viewModel.rows.isEmpty, "held by the store, drawn by nothing")
        #expect(viewModel.listState == .empty)
    }
}
