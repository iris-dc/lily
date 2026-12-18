import Foundation
import Testing
@testable import lily

/// A read of the page that was out when its request went through, and answers after: whatever it brings (the
/// start taken, by that very request; the offer changed; the coach paused), the sheet that says the request
/// was sent stays, with its request, and so does the page under it, which is being left.
@MainActor
struct CoachScheduleSentReadsTests {
    private typealias Harness = CoachScheduleHarness

    private let harness = Harness()
    private var logger: SpyLogger { harness.coaching.logger }

    /// The view model whose request for Tuesday 16:00 went through while a read of its coach, begun by a
    /// change, was parked; the read's task.
    private func makeSentWithAReadOut() async -> (viewModel: CoachScheduleViewModel, read: Task<Void, Never>) {
        let viewModel = await harness.makeLoadedViewModel()
        viewModel.tap(Harness.tuesdayAtFour)
        viewModel.beginRequest()
        harness.coaching.changes.recordChange()
        harness.repository.coachHold.isEnabled = true
        let read = Task { await viewModel.load() }
        await settle { harness.repository.coachHold.isHolding }
        await viewModel.submitRequest()
        return (viewModel, read)
    }

    /// What every one of these reads must leave: the request on its sheet, the sheet saying it was sent, the
    /// choice, and the page open.
    private func expectUntouched(_ viewModel: CoachScheduleViewModel) {
        #expect(viewModel.sent != nil && viewModel.request != nil && viewModel.selectedStart == Harness.tuesdayAtFour)
        #expect(!viewModel.isClosed && harness.sheet.presented != nil && harness.sheet.sent != nil)
    }

    @Test func aReadThatShowsTheStartTakenLeavesTheSheetAndItsRequest() async {
        let (viewModel, read) = await makeSentWithAReadOut()
        harness.answer([CoachSlot(startsAt: Harness.tuesdayAtFour, free: false)])
        harness.repository.coachHold.release()
        await read.value

        expectUntouched(viewModel)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "no longer free") == 0, "taken by this very request")
    }

    @Test func aReadThatShowsTheOfferChangedLeavesTheSheetAndItsRequest() async {
        let (viewModel, read) = await makeSentWithAReadOut()
        let dearer = CoachOffer.fixture(euros: 55)
        harness.repository.coaches[harness.coach.id] = Coach.fixture(offers: [dearer, Harness.extended])
        harness.repository.coachHold.release()
        await read.value

        expectUntouched(viewModel)
        #expect(viewModel.offer == dearer, "the page shows the coach as read")
        #expect(logger.count(in: .coaches, at: .info, mentioning: "changed; the choice is dropped") == 0)
    }

    @Test func aReadThatShowsTheCoachPausedLeavesThePageItsSheetStandsOn() async {
        let (viewModel, read) = await makeSentWithAReadOut()
        harness.repository.coaches[harness.coach.id] = Coach.fixture(offers: [Harness.lesson, Harness.extended], listed: false)
        harness.repository.coachHold.release()
        await read.value

        expectUntouched(viewModel)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "takes no bookings any more") == 1)
    }
}
