import Foundation
import Testing
@testable import lily

/// A page of starts after the app was away, and as its clock moves on: a start somebody else took meanwhile, or
/// one whose time came, reaches the page by no notice. What it keeps is stale once the app was in the
/// background. A start that came too close to be asked for is neither chosen nor sent on the booking page;
/// a session's new time owes no lead, so there only a start that is not ahead any more is neither.
@MainActor
struct CoachStartsReturnTests {
    private typealias Schedule = CoachScheduleHarness
    private typealias NewTime = NewTimeHarness

    private static let tuesdayAtFour = Schedule.tuesdayAtFour
    /// Half an hour before Tuesday's four o'clock start: inside the hour a start must be ahead by.
    private static let tooClose = CoachTime.instant("2026-12-08", "15:30")

    private func cell(_ model: any CoachStartsPicking, _ time: String) -> WeekGrid.Cell? {
        model.grid?.cell(day: 1, row: CoachTime.time(time))
    }

    @Test func theRuleIsTheBackendsLeadOfAnHour() {
        let start = Self.tuesdayAtFour
        #expect(CoachSlot.canBeAskedFor(start, at: start.addingTimeInterval(-AppConfig.Coaches.minLead)))
        #expect(!CoachSlot.canBeAskedFor(start, at: start.addingTimeInterval(1 - AppConfig.Coaches.minLead)))
        #expect(!CoachSlot.canBeAskedFor(start, at: start.addingTimeInterval(.hour)))
    }

    /// The backend takes a new time that lies ahead, however near (`must be in the future`).
    @Test func aNewTimeOwesNoLeadOnlyToLieAhead() {
        let start = Self.tuesdayAtFour
        #expect(CoachSlot.canBeProposed(start, at: start.addingTimeInterval(-1)))
        #expect(!CoachSlot.canBeProposed(start, at: start))
        #expect(!CoachSlot.canBeProposed(start, at: start.addingTimeInterval(.minute)))
    }

    @Test func aReturnFromTheBackgroundReadsTheWeekOnScreenAgain() async {
        let harness = Schedule()
        let viewModel = await harness.makeLoadedViewModel()
        let read = harness.repository.slotRequests.count
        await viewModel.load()
        #expect(harness.repository.slotRequests.count == read, "the premise: a kept week costs no request")
        viewModel.tap(Self.tuesdayAtFour)

        harness.answer([CoachSlot(startsAt: Self.tuesdayAtFour, free: false)])
        harness.stays.appWentToBackground()
        await viewModel.load()

        let again = harness.repository.slotRequests.count
        #expect(again > read && cell(viewModel, "16:00") == .taken(startsAt: Self.tuesdayAtFour))
        #expect(viewModel.selectedStart == nil, "the start somebody took while the app was away is no choice any more")

        await viewModel.load()
        #expect(harness.repository.slotRequests.count == again, "once for the return")
    }

    @Test func aStartWhoseTimeCameIsNotChosenAndTheWeeksAreReadAgain() async {
        let harness = Schedule()
        let viewModel = await harness.makeLoadedViewModel()
        let read = harness.repository.slotRequests.count
        harness.clock.now = Self.tooClose
        harness.answer([CoachSlot(startsAt: Self.tuesdayAtFour, free: false)])

        viewModel.tap(Self.tuesdayAtFour)

        #expect(viewModel.selectedStart == nil)
        await settle { cell(viewModel, "16:00") == .taken(startsAt: Self.tuesdayAtFour) }
        #expect(harness.repository.slotRequests.count > read)
        #expect(harness.coaching.logger.count(in: .coaches, at: .info, mentioning: "came too close", "reading again") == 1)
    }

    /// Chosen in good time and left chosen: Continue raises no sheet for a start that would only be refused.
    @Test func aChoiceWhoseTimeCameRaisesNoRequestAndIsLetGoByTheFreshAnswer() async {
        let harness = Schedule()
        let viewModel = await harness.makeLoadedViewModel()
        viewModel.tap(Self.tuesdayAtFour)
        #expect(viewModel.selectedStart == Self.tuesdayAtFour)
        harness.clock.now = Self.tooClose
        harness.answer([CoachSlot(startsAt: Self.tuesdayAtFour, free: false)])

        viewModel.beginRequest()

        #expect(viewModel.request == nil && harness.sheet.presented == nil)
        await settle { viewModel.selectedStart == nil }
        #expect(cell(viewModel, "16:00") == .taken(startsAt: Self.tuesdayAtFour))
    }

    @Test func theNewTimePageReadsItsWeekAgainAfterAReturnFromTheBackground() async {
        let harness = NewTime()
        let viewModel = await harness.makeLoadedViewModel(for: harness.seedSession())
        let read = harness.bookings.moveSlotRequests.count
        await viewModel.load()
        #expect(harness.bookings.moveSlotRequests.count == read, "the premise: a kept week costs no request")
        viewModel.tap(NewTime.tuesdayAtSix)

        harness.answer([CoachSlot(startsAt: NewTime.tuesdayAtSix, free: false)])
        harness.stays.appWentToBackground()
        await viewModel.load()

        let again = harness.bookings.moveSlotRequests.count
        #expect(again > read && cell(viewModel, "18:00") == .taken(startsAt: NewTime.tuesdayAtSix))
        #expect(viewModel.selectedStart == nil)

        await viewModel.load()
        #expect(harness.bookings.moveSlotRequests.count == again, "once for the return")
    }

    /// A session at six that runs late, ten minutes to six: half past six is a start like any other.
    @Test func aNewTimeInsideTheHourIsChosenAndProposed() async {
        let harness = NewTime()
        let halfPastSix = CoachTime.instant("2026-12-08", "18:30")
        harness.answer([CoachSlot(startsAt: NewTime.tuesdayAtSix, free: false), CoachSlot(startsAt: halfPastSix, free: true)])
        let viewModel = await harness.makeLoadedViewModel(for: harness.seedSession(startsAt: NewTime.tuesdayAtSix))
        let read = harness.bookings.moveSlotRequests.count
        harness.clock.now = CoachTime.instant("2026-12-08", "17:50")

        viewModel.tap(halfPastSix)

        #expect(viewModel.selectedStart == halfPastSix)
        #expect(await viewModel.propose())
        #expect(harness.bookings.sessionChanges == [.proposed(id: "session", startsAt: halfPastSix)])
        #expect(harness.handed.map(\.proposal?.startsAt) == [halfPastSix] && harness.presentedError == nil)
        #expect(harness.bookings.moveSlotRequests.count == read, "a start that lies ahead costs no second read")
        #expect(harness.coaching.logger.count(in: .coaches, at: .info, mentioning: "not ahead any more") == 0)
    }

    /// Chosen in good time and left chosen until its time came: nothing is sent, and the fresh answer, which
    /// holds no start that is not ahead as free, lets the choice go, so the button is not left enabled and dead.
    @Test func aNewTimeWhoseTimeCameIsNeitherChosenNorProposed() async {
        let harness = NewTime()
        let viewModel = await harness.makeLoadedViewModel(for: harness.seedSession(startsAt: NewTime.saturdayAtNine))
        viewModel.tap(NewTime.tuesdayAtSix)
        #expect(viewModel.selectedStart == NewTime.tuesdayAtSix)
        harness.clock.now = NewTime.tuesdayAtSix
        harness.answer([CoachSlot(startsAt: NewTime.tuesdayAtSix, free: false),
                        CoachSlot(startsAt: NewTime.saturdayAtNine, free: false)])

        #expect(await viewModel.propose() == false)

        #expect(harness.bookings.sessionChanges.isEmpty && harness.presentedError == nil, "nothing was sent")
        await settle { viewModel.selectedStart == nil }
        #expect(cell(viewModel, "18:00") == .taken(startsAt: NewTime.tuesdayAtSix))
        #expect(harness.coaching.logger.count(in: .coaches, at: .info, mentioning: "not ahead any more", "reading again") == 1)

        viewModel.tap(NewTime.tuesdayAtSix)
        #expect(viewModel.selectedStart == nil, "a start whose time came is no choice")
    }
}
