import Foundation
import Testing
@testable import lily

/// A write of one's own brings a store or a pane up to what its answer holds, and only that: a change the answer
/// cannot hold (a notice that arrived meanwhile) is still owed a read.
@MainActor
struct CoachesFreshStampTests {
    private let harness = CoachHarness()

    @Test func theBookingsStoreStillReadsAChangeRecordedBeforeItsOwnWrite() async {
        let store = harness.myBookings
        await store.loadIfStale()
        store.apply(.fixture(id: "b-own"))
        await store.loadIfStale()
        #expect(harness.bookings.listedRoles.count == 1, "its own write alone costs no read")

        harness.changes.recordChange()
        store.apply(.fixture(id: "b-next"))
        await store.loadIfStale()

        #expect(harness.bookings.listedRoles.count == 2, "the change before it was never read")
    }

    /// The save's answer is the whole coach as the backend held it when the save was sent, so it stands for every
    /// change recorded before that; one recorded while the save was out is still owed a read.
    @Test func theOwnCoachStoreIsCurrentAfterItsSaveButForAChangeRecordedWhileItWasOut() async {
        harness.ownCoach.stored = .fixture(id: TestFixtures.user.id, weeklyHours: [.fixture()])
        let store = harness.makeMyCoachStore()
        await store.loadIfStale()
        store.markStale()
        #expect(await store.save(.fixture()).coach != nil)
        await store.loadIfStale()
        #expect(harness.ownCoach.loadCount == 1, "the answer postdates the change: no read")

        harness.ownCoach.saveHold.isEnabled = true
        let save = Task { await store.save(.fixture()) }
        await settle(until: { harness.ownCoach.saveHold.isHolding })
        store.markStale()
        harness.ownCoach.saveHold.release()
        #expect(await save.value.coach != nil)
        await store.loadIfStale()

        #expect(harness.ownCoach.loadCount == 2, "the change arrived after the save was sent")
    }

    /// A request arrived while an approval was out: the approval's landing must not mark the pane's list current.
    @Test func theCoachingPaneStillReadsAChangeThatArrivedWhileItsWriteWasOut() async {
        let pane = CoachingDashboardHarness()
        let piotr = pane.seed("piotr", "2026-12-08", "18:00")
        let viewModel = pane.makeViewModel()
        await viewModel.loadIfStale()
        let reads = pane.repository.listedRoles.count

        pane.repository.approvalHold.isEnabled = true
        let approval = Task { await viewModel.approve(piotr) }
        await settle(until: { pane.repository.approvalHold.isHolding })
        pane.coaching.changes.recordChange()
        pane.repository.approvalHold.release()
        await approval.value
        await viewModel.loadIfStale()

        #expect(pane.repository.listedRoles.count == reads + 1)
        #expect(pane.repository.approvedIDs == ["piotr"])
    }
}
