import Foundation
import Testing
@testable import lily

/// A write on the Coaching pane's packs that the backend refuses or that fails: the popup says why once, and the
/// row follows what the writer left in the store. A pack that moved meanwhile was read back and shows as it
/// stands; one the backend no longer has leaves at the pane's next look; after anything else the row stays for
/// another try.
@MainActor
struct CoachingPacksRefusalTests {
    private typealias Harness = CoachingPacksHarness

    private let harness = Harness()
    private var repository: FakePackRepository { harness.repository }
    private var coachID: String { TestFixtures.user.id }

    /// The request was withdrawn meanwhile: the popup says why, the pack is read again, and its row is gone.
    @Test func aRefusalIsShownAndThePackIsReadAgain() async {
        let piotr = harness.seed("piotr", from: "Piotr")
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        repository.stored["piotr"] = piotr.cancelling(at: Harness.asked + .hour)
        repository.writeError = AppError.packNotPending

        let landed = await viewModel.approve(piotr)

        #expect(!landed && harness.presentedError == .packNotPending && viewModel.busy.isEmpty)
        #expect(repository.lookups == ["\(coachID)/piotr"], "the pack is read again")
        #expect(viewModel.layout.requests.isEmpty && harness.store.pack(id: "piotr")?.status == .cancelled)
        #expect(!viewModel.canAnswer(piotr), "the row the tap came from shows a request that is gone")
        #expect(harness.logger.count(in: .coaches, at: .debug, mentioning: "Pack piotr was not changed") == 1)
    }

    /// The other side closed the pack meanwhile: the same for a close.
    @Test func aCloseRefusedBecauseThePackEndedLeavesPacks() async {
        let mia = harness.seed("mia", from: "Mia", used: 1)
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        repository.stored["mia"] = mia.closing(by: .booker, at: Harness.asked + .day)
        repository.writeError = AppError.packNotActive

        let landed = await viewModel.close(mia)

        #expect(!landed && harness.presentedError == .packNotActive && repository.lookups.count == 1)
        #expect(viewModel.layout.held.isEmpty && harness.store.pack(id: "mia")?.closedBy == .booker)
    }

    /// The backend no longer has the pack: the popup says so once, there is nothing to read back or keep, and
    /// the writer records the change the pane's look is keyed on, so the next look reads the side and the row
    /// leaves instead of earning the same refusal at every tap. The same for a request that is gone.
    @Test func aWriteOnAPackTheBackendNoLongerHasReadsTheSideAgainAndTheRowLeaves() async {
        let mia = harness.seed("mia", from: "Mia", hoursAgo: 30, used: 1)
        let piotr = harness.seed("piotr", from: "Piotr")
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        repository.stored["mia"] = nil
        let before = harness.packs.changes.version

        let closed = await viewModel.close(mia)

        #expect(!closed && harness.presentedError == .packNotFound && harness.reports == 1 && viewModel.busy.isEmpty)
        #expect(repository.lookups.isEmpty && viewModel.layout.held.map(\.id) == ["mia"], "nothing to read back or keep")
        #expect(harness.packs.changes.version == before + 1, "the change the pane's look is keyed on")
        let read = await viewModel.loadIfStale()
        #expect(read && repository.listedRoles == [.coach, .coach], "stale by that change, with no clock passed")
        #expect(viewModel.layout.held.isEmpty && !viewModel.canClose(mia), "the row left")
        #expect(viewModel.layout.requests.map(\.id) == ["piotr"], "what the backend still has stays")

        repository.stored["piotr"] = nil
        let approved = await viewModel.approve(piotr)
        #expect(!approved && harness.presentedError == .packNotFound && harness.reports == 2)
        await viewModel.loadIfStale()
        #expect(viewModel.layout.requests.isEmpty && !viewModel.canAnswer(piotr) && repository.listedRoles.count == 3)
    }

    @Test func aWriteThatFailedKeepsTheRowForAnotherTry() async {
        let piotr = harness.seed("piotr", from: "Piotr")
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        repository.writeError = AppError.packActionFailed
        repository.lookupError = AppError.network

        let landed = await viewModel.approve(piotr)

        #expect(!landed && harness.presentedError == .packActionFailed)
        #expect(viewModel.layout.requests.map(\.id) == ["piotr"] && viewModel.canAnswer(piotr), "the buttons are free again")
    }

    /// Too many requests for now is an answer about the caller, not about the pack: told once, with nothing read
    /// back or recorded, and the row stays to be answered later.
    @Test func aWriteTheBackendPutsOffKeepsTheRowAndReadsNothing() async {
        let piotr = harness.seed("piotr", from: "Piotr")
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        repository.writeError = AppError.rateLimited(retryAfter: 60)

        let landed = await viewModel.approve(piotr)

        #expect(!landed && harness.presentedError == .rateLimited(retryAfter: 60) && harness.reports == 1)
        #expect(repository.lookups.isEmpty && repository.listedRoles.count == 1 && harness.packs.changes.version == 0)
        #expect(viewModel.layout.requests.map(\.id) == ["piotr"] && viewModel.canAnswer(piotr) && viewModel.busy.isEmpty)
    }
}
