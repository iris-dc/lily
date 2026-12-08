import Foundation
import Testing
@testable import lily

/// One rule of general availability as its editor fills it: the weekdays, the hours on the half-hour grid, and the
/// times its two pickers offer.
@MainActor
struct HoursRuleDraftTests {
    @Test func aNewRuleIsTheOneACoachIsOfferedFirst() {
        let draft = HoursRuleDraft()

        #expect(draft.days == [1, 2, 3, 4, 5] && draft.from == CoachTime.time("08:00") && draft.to == CoachTime.time("17:00"))
        #expect(draft.issues.isEmpty && draft.rule == WeeklyHours.firstOffered)
        #expect(WeeklyHours.firstOffered == WeeklyHours.fixture(days: [1, 2, 3, 4, 5], from: 8, to: 17))
    }

    @Test func aRuleNeedsADayAndAnEndAfterItsStart() {
        var draft = HoursRuleDraft()
        draft.days = []
        #expect(draft.issues == [.daysMissing] && draft.rule == nil)

        draft.to = draft.from
        #expect(draft.issues == [.daysMissing, .endNotAfterStart])
        draft.days = [2]
        draft.to = CoachTime.time("07:30")
        #expect(draft.issues == [.endNotAfterStart] && draft.rule == nil)
    }

    @Test func theRuleIsStoredWithItsWeekdaysMondayFirst() {
        let evening = CoachTime.time("18:00")
        let draft = HoursRuleDraft(days: [7, 1, 3], from: evening, to: .endOfDay)
        #expect(draft.rule == WeeklyHours(days: [1, 3, 7], from: evening, to: .endOfDay), "an end at midnight is one")

        let weekend = WeeklyHours.fixture(days: [6, 7], from: 9, to: 13)
        #expect(HoursRuleDraft(rule: weekend).rule == weekend)

        let offGrid = HoursRuleDraft(days: [1], from: ClockTime(hour: 8, minute: 15), to: ClockTime(hour: 9))
        #expect(offGrid.issues.isEmpty && offGrid.rule == nil, "a time off the half-hour grid is never stored")
    }

    /// A start at or past the end moves the end an hour on, so the rule stays a stretch of time.
    @Test func movingTheStartPastTheEndMovesTheEndAlong() {
        var draft = HoursRuleDraft()

        draft.setStart(CoachTime.time("16:00"))
        #expect(draft.from == CoachTime.time("16:00") && draft.to == CoachTime.time("17:00"), "an end still ahead stays")
        draft.setStart(CoachTime.time("17:00"))
        #expect(draft.to == CoachTime.time("18:00"))
        draft.setStart(CoachTime.time("20:30"))
        #expect(draft.to == CoachTime.time("21:30"))
        draft.setStart(CoachTime.time("23:30"))
        #expect(draft.to == ClockTime.endOfDay && draft.issues.isEmpty, "never past midnight")
    }

    @Test func theStartsAreEveryHalfHourAndTheEndsEveryOneAfterTheStart() {
        let starts = HoursRuleDraft.starts
        #expect(starts.count == 48 && starts.first == ClockTime.midnight && starts.last == CoachTime.time("23:30"))

        var draft = HoursRuleDraft()
        #expect(draft.ends.count == 32 && draft.ends.first == CoachTime.time("08:30") && draft.ends.last == ClockTime.endOfDay)
        draft.setStart(CoachTime.time("23:30"))
        #expect(draft.ends == [ClockTime.endOfDay])
    }

    @Test func aTapOnADayPicksItOrLetsItGo() {
        var draft = HoursRuleDraft()

        draft.toggle(day: 6)
        draft.toggle(day: 1)

        #expect(draft.days == [2, 3, 4, 5, 6] && draft.rule?.days == [2, 3, 4, 5, 6])
    }

    @Test func everyIssueHasALineOfItsOwn() {
        let lines = HoursRuleDraft.Issue.allCases.map(AppBranding.Coaches.Hours.message(for:))

        #expect(lines.allSatisfy { !$0.isEmpty } && Set(lines).count == HoursRuleDraft.Issue.allCases.count)
    }
}
