import Foundation
import Testing
@testable import lily

/// "My packs" against a backend that moved on: a pack it no longer has, a request its coach answered meanwhile,
/// a second tap while a write is out, and what the section's arrival and a card's meter follow.
@MainActor
struct MyPacksStaleCardTests {
    private let harness = PlayerPackHarness()
    private var packs: FakePackRepository { harness.packs }

    /// The view model with the caller's packs read.
    private func makeLoaded() async -> MyPacksViewModel {
        let viewModel = harness.makeMyPacksViewModel()
        await viewModel.load()
        return viewModel
    }

    /// A pack went with its coach's account. Close is refused as not found and reported; the writer tells the
    /// lists, which is what the pane's read of the packs is keyed on, and that read takes the card away, so
    /// no second tap earns the same popup.
    @Test func aPackTheBackendNoLongerHasLeavesWithThePanesNextRead() async {
        let active = harness.activePack()
        let waiting = harness.waitingPack()
        harness.seed(active, waiting)
        let viewModel = await makeLoaded()
        packs.stored[active.id] = nil

        await viewModel.confirm(.close(active))

        #expect(harness.presentedError == .packNotFound && packs.writes == ["close coach-1/\(active.id)"])
        #expect(harness.changes.version == 1, "the counter the pane's read is keyed on moved")
        #expect(viewModel.listings.map { $0.id } == [active.id, waiting.id] && viewModel.writing.isEmpty)

        await viewModel.load()

        #expect(viewModel.listings.map { $0.id } == [waiting.id] && packs.listedRoles == [.booker, .booker])
        #expect(harness.logger.count(in: .ui, at: .info, mentioning: "Presenting error") == 1)
    }

    /// The coach approved the request while its card still offered Withdraw: the withdrawal is refused and
    /// reported, the pack is read back, and the card is the approved pack's at once, without a read of the list.
    @Test func aRequestTheCoachAnsweredMeanwhileBecomesTheApprovedPacksCard() async throws {
        let waiting = harness.waitingPack()
        harness.seed(waiting)
        let viewModel = await makeLoaded()
        packs.stored[waiting.id] = waiting.approving(at: .now)
        packs.writeError = AppError.packNotPending

        await viewModel.confirm(.withdraw(waiting))

        let card = try #require(viewModel.listings.first)
        #expect(harness.presentedError == .packNotPending && packs.lookups == ["coach-1/\(waiting.id)"])
        #expect(!card.isWaiting && card.offersBooking && card.offersClose && !card.offersWithdraw)
        #expect(packs.listedRoles == [.booker], "the pack was read back, not the list")
    }

    /// Close is confirmed and its write is out: the card stays, a tap on Close asks nothing, and a second yes
    /// sends nothing. The same guard holds a withdrawal.
    @Test func aSecondTapWhileACloseOrAWithdrawalIsOutIsDropped() async {
        let active = harness.activePack()
        let waiting = harness.waitingPack()
        harness.seed(active, waiting)
        let viewModel = await makeLoaded()
        harness.held.changeHold.isEnabled = true
        let close = Task { await viewModel.confirm(.close(active)) }
        await settle { harness.held.changeHold.isHolding }
        #expect(viewModel.writing == [active.id] && viewModel.listings.count == 2)

        viewModel.askToClose(active)
        #expect(viewModel.question == nil, "nothing is asked of a pack whose write is out")
        await viewModel.confirm(.close(active))
        let withdrawal = Task { await viewModel.confirm(.withdraw(waiting)) }
        await settle { packs.writes.count == 2 }
        viewModel.askToWithdraw(waiting)
        await viewModel.confirm(.withdraw(waiting))
        #expect(viewModel.question == nil && viewModel.writing == [active.id, waiting.id])
        #expect(packs.writes == ["close coach-1/\(active.id)", "cancel coach-1/\(waiting.id)"])

        harness.held.changeHold.release()
        await close.value
        await withdrawal.value

        #expect(viewModel.writing.isEmpty && viewModel.listings.isEmpty && packs.writes.count == 2)
        #expect(harness.presentedError == nil)
    }

    /// The pane moves its cards on which packs are listed: the first answer of the packs' read brings its card
    /// in, a request taken back leaves the list at once, and a read that failed lists nothing.
    @Test func theCardsFollowWhichPacksAreListed() async {
        let waiting = harness.waitingPack()
        harness.seed(waiting)
        let viewModel = harness.makeMyPacksViewModel()
        #expect(viewModel.listings.isEmpty, "nothing is listed before the read answers")

        await viewModel.load()
        #expect(viewModel.listings.map(\.id) == [waiting.id])
        await viewModel.confirm(.withdraw(waiting))
        #expect(viewModel.listings.isEmpty, "the withdrawn request's card has left")

        let offline = PlayerPackHarness()
        offline.packs.listError = AppError.network
        let unread = offline.makeMyPacksViewModel()
        await unread.load()
        #expect(unread.listings.isEmpty && offline.presentedError == .network)
    }

    /// The meter fills what the pack has left, within its bounds whatever counts the backend sent.
    @Test func aCountOutOfRangeFillsTheMeterWithinItsBounds() throws {
        let over = ContractSamples.activePack.replacingOccurrences(of: #""remaining":2"#, with: #""remaining":9"#)
        let under = ContractSamples.activePack.replacingOccurrences(of: #""remaining":2"#, with: #""remaining":-1"#)
        let tooMany = try ContractSamples.decode(SessionPack.self, from: over)
        let tooFew = try ContractSamples.decode(SessionPack.self, from: under)

        #expect(tooMany.remaining == 9 && tooMany.leftShare == 1 && MyPackListing(tooMany)?.leftShare == 1)
        #expect(tooFew.remaining == -1 && tooFew.leftShare == 0 && MyPackListing(tooFew)?.leftShare == 0)
        #expect(SessionPack.active(used: 3).leftShare == 0.4)
    }
}
