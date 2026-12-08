import Foundation
import Testing
@testable import lily

/// One tap on the coach's own week grid: the date's hours with the half hour opened or closed, written as that
/// date's override, shown at once and sent in the order of the taps.
@MainActor
struct CoachingScheduleOverrideTests {
    private typealias Harness = CoachingScheduleHarness
    private typealias Write = ScriptedScheduleRepository.HoursWrite

    /// Tuesday's hours before the tap, the half hour tapped, and the hours the date is given.
    struct Toggle: Sendable, CustomTestStringConvertible {
        let testDescription: String
        let hours: [HoursInterval]
        let tap: String
        let written: [HoursInterval]
    }

    /// `nonisolated`: `@Test(arguments:)` reads it off the main actor.
    nonisolated private static let toggles: [Toggle] = [
        Toggle(testDescription: "closing the middle of a stretch splits it in two",
               hours: [HoursInterval("09:00", "12:00")],
               tap: "10:00",
               written: [HoursInterval("09:00", "10:00"), HoursInterval("10:30", "12:00")]),
        Toggle(testDescription: "closing a stretch's first half hour trims its start",
               hours: [HoursInterval("09:00", "12:00")],
               tap: "09:00",
               written: [HoursInterval("09:30", "12:00")]),
        Toggle(testDescription: "closing a stretch's last half hour trims its end",
               hours: [HoursInterval("09:00", "12:00")],
               tap: "11:30",
               written: [HoursInterval("09:00", "11:30")]),
        Toggle(testDescription: "closing the only open half hour closes the day",
               hours: [HoursInterval("09:00", "09:30")],
               tap: "09:00",
               written: []),
        Toggle(testDescription: "opening the half hour after a stretch extends it",
               hours: [HoursInterval("09:00", "12:00")],
               tap: "12:00",
               written: [HoursInterval("09:00", "12:30")]),
        Toggle(testDescription: "opening the half hour before a stretch extends it",
               hours: [HoursInterval("09:00", "12:00")],
               tap: "08:30",
               written: [HoursInterval("08:30", "12:00")]),
        Toggle(testDescription: "opening the gap between two stretches joins them",
               hours: [HoursInterval("09:00", "10:00"), HoursInterval("10:30", "12:00")],
               tap: "10:00",
               written: [HoursInterval("09:00", "12:00")]),
        Toggle(testDescription: "opening a half hour away from the others adds a stretch",
               hours: [HoursInterval("09:00", "12:00")],
               tap: "15:00",
               written: [HoursInterval("09:00", "12:00"), HoursInterval("15:00", "15:30")]),
        Toggle(testDescription: "opening a half hour of a closed day gives it its only stretch",
               hours: [],
               tap: "15:00",
               written: [HoursInterval("15:00", "15:30")]),
    ]

    private let harness = Harness()

    /// A day on the general hours gets hours of its own, made from the general ones.
    @Test(arguments: toggles)
    func aTapWritesTheDatesHoursWithTheHalfHourToggled(toggle: Toggle) async {
        harness.open(toggle.hours)
        let viewModel = await harness.makeLoadedViewModel()

        await viewModel.tapTuesday(toggle.tap)

        #expect(harness.writes == [Write(day: Harness.tuesday, hours: toggle.written)])
        #expect(harness.repository.overrides[Harness.tuesday] == toggle.written && !viewModel.hitStretchLimit)
        #expect(viewModel.isChanged(day: Harness.tuesdayColumn) && harness.presentedError == nil)
    }

    /// The date's own hours are what a tap edits, whatever the general hours of its weekday say.
    @Test func aDateWithHoursOfItsOwnIsEditedFromThem() async {
        harness.open([HoursInterval("09:00", "12:00")])
        harness.repository.overrides[Harness.tuesday] = [HoursInterval("14:00", "16:00")]
        let viewModel = await harness.makeLoadedViewModel()
        #expect(viewModel.isChanged(day: Harness.tuesdayColumn) && viewModel.tuesdayCell("09:00") == .closed)

        await viewModel.tapTuesday("14:00")
        await viewModel.tapTuesday("09:00")

        let trimmed = Write(day: Harness.tuesday, hours: [HoursInterval("14:30", "16:00")])
        let opened = Write(day: Harness.tuesday, hours: [HoursInterval("09:00", "09:30"), HoursInterval("14:30", "16:00")])
        #expect(harness.writes == [trimmed, opened])
    }

    /// The grid shows the half hour toggled before the write answers, and a write that landed costs no read.
    @Test func theGridShowsTheEditAtOnceAndAWriteThatLandedCostsNoRead() async {
        harness.open([HoursInterval("09:00", "12:00")])
        let viewModel = await harness.makeLoadedViewModel()
        let repository = harness.repository
        let before = viewModel.loadKey
        #expect(viewModel.tuesdayCell("10:00") == .open(startsAt: CoachTime.instant("2026-12-08", "10:00")))
        #expect(!viewModel.isChanged(day: Harness.tuesdayColumn))

        repository.writeHold.isEnabled = true
        let tap = Task { await viewModel.tapTuesday("10:00") }
        await settle(until: { repository.writeHold.isHolding })
        #expect(viewModel.tuesdayCell("10:00") == .closed && viewModel.isChanged(day: Harness.tuesdayColumn))
        repository.writeHold.release()
        await tap.value

        #expect(viewModel.loadKey != before, "the write moved the counter, so the view's task runs again")
        await viewModel.load()
        #expect(repository.weekReads.count == 1 && viewModel.tuesdayCell("10:00") == .closed)
        #expect(harness.presentedError == nil)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Hours of 2026-12-08 set") == 1)
    }

    /// Two quick taps on one day go out one after the other, so neither undoes the other.
    @Test func twoTapsOnOneDayAreWrittenInOrderAndTheSecondContainsTheFirst() async {
        harness.open([HoursInterval("09:00", "12:00")])
        let viewModel = await harness.makeLoadedViewModel()
        let repository = harness.repository

        repository.writeHold.isEnabled = true
        let first = Task { await viewModel.tapTuesday("10:00") }
        await settle(until: { repository.writeHold.isHolding })
        let second = Task { await viewModel.tapTuesday("11:00") }
        await drain()
        #expect(repository.hoursWrites.count == 1, "the second write waits for the first")
        repository.writeHold.release()
        await first.value
        await second.value

        let split = [HoursInterval("09:00", "10:00"), HoursInterval("10:30", "12:00")]
        let splitTwice = [HoursInterval("09:00", "10:00"), HoursInterval("10:30", "11:00"), HoursInterval("11:30", "12:00")]
        #expect(harness.writes == [Write(day: Harness.tuesday, hours: split), Write(day: Harness.tuesday, hours: splitTwice)])
        #expect(repository.overrides[Harness.tuesday] == splitTwice && repository.weekReads.count == 1)
    }

    /// The store told the popup; the grid goes back to what the backend holds.
    @Test func aWriteThatFailedIsReportedAndTheWeekIsReadAgain() async {
        harness.open([HoursInterval("09:00", "12:00")])
        let viewModel = await harness.makeLoadedViewModel()
        harness.repository.writeError = AppError.availabilityUpdateFailed

        await viewModel.tapTuesday("10:00")

        #expect(harness.presentedError == .availabilityUpdateFailed && harness.repository.weekReads.count == 2)
        #expect(viewModel.tuesdayCell("10:00") == .open(startsAt: CoachTime.instant("2026-12-08", "10:00")))
        #expect(!viewModel.isChanged(day: Harness.tuesdayColumn) && harness.repository.overrides.isEmpty)
    }

    /// A date keeps at most six stretches of hours: a tap that would make a seventh is held, and says so.
    @Test func aTapThatWouldMakeASeventhStretchWritesNothing() async {
        let six = [7, 9, 11, 13, 15, 17].map { HoursInterval(from: ClockTime(hour: $0), to: ClockTime(hour: $0 + 1)) }
        harness.open(six)
        let viewModel = await harness.makeLoadedViewModel()

        await viewModel.tapTuesday("19:00")
        #expect(viewModel.hitStretchLimit && harness.writes.isEmpty && viewModel.tuesdayCell("19:00") == .closed)

        await viewModel.tapTuesday("18:00")
        #expect(!viewModel.hitStretchLimit, "the next edit clears it")
        #expect(harness.writes.count == 1 && harness.writes.last?.hours?.last == HoursInterval("17:00", "18:30"))

        await viewModel.tapTuesday("20:30")
        #expect(viewModel.hitStretchLimit && harness.writes.count == 1)
        viewModel.showNextWeek()
        #expect(!viewModel.hitStretchLimit, "and so does another week, which the hint says nothing about")
    }
}
