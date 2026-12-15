import Foundation
import Testing
@testable import lily

/// The edits the coach's screens make to a draft: the sports' bubbles, the offers list and the weekly rules. The
/// area and the venue have `CoachDraftPlaceTests`.
@MainActor
struct CoachDraftEditingTests {
    @Test func upToThreeSportsAreChosenAndAChosenOneIsLetGo() {
        var draft = CoachDraft()
        let sports: [EventType] = [.tennis, .padel, .squash, .golf]

        for sport in sports { draft.toggle(sport) }
        #expect(draft.types == [.tennis, .padel, .squash] && !draft.canAddSport, "the fourth finds no room")

        draft.toggle(.padel)
        #expect(draft.types == [.tennis, .squash] && draft.canAddSport)
        draft.toggle(.golf)
        #expect(draft.types == [.tennis, .squash, .golf])
    }

    @Test func anOfferReplacesTheOneWithItsIdOrJoinsWhileThereIsRoom() {
        var draft = CoachDraft.fixture()
        let first = draft.offers[0]

        draft.put(CoachOffer(id: first.id, name: "Long lesson", minutes: 90, price: first.price))
        #expect(draft.offers.map(\.name) == ["Long lesson"] && draft.offers[0].minutes == 90)

        for number in 2...7 { draft.put(CoachOffer.fixture(id: "offer-\(number)")) }
        #expect(draft.offers.count == 6 && draft.offers.last?.id == "offer-6" && !draft.canAddOffer, "nothing past six")

        draft.put(CoachOffer.fixture(id: "offer-6", name: "Renamed"))
        #expect(draft.offers.count == 6 && draft.offers.last?.name == "Renamed", "a full list still takes an edit")
    }

    @Test func anOfferIsRemovedButNeverTheLast() {
        var draft = CoachDraft.fixture()
        draft.put(CoachOffer.fixture(id: "second"))

        draft.removeOffer(id: "nobody")
        #expect(draft.offers.count == 2 && draft.canRemoveOffer)
        draft.removeOffer(id: "second")
        #expect(draft.offers.count == 1 && !draft.canRemoveOffer)
        let last = draft.offers[0].id
        draft.removeOffer(id: last)
        #expect(draft.offers.map(\.id) == [last], "a coach keeps at least one offer")
    }

    /// A saved rule takes its place or joins the others, and the list is then kept as the fewest rules that say
    /// the same hours, in their own order.
    @Test func aRuleIsPutInItsPlaceAndTheListIsKeptInOrder() {
        var draft = CoachDraft.fixture()
        let saturday = WeeklyHours.fixture(days: [6], from: 9, to: 13)
        let weekend = WeeklyHours.fixture(days: [6, 7], from: 10, to: 14)
        let wednesday = WeeklyHours.fixture(days: [3], from: 8, to: 9)

        draft.put(saturday, at: nil)
        #expect(draft.weeklyHours == [.fixture(), saturday])
        draft.put(weekend, at: 1)
        #expect(draft.weeklyHours == [.fixture(), weekend])
        draft.put(wednesday, at: 9)
        #expect(draft.weeklyHours == [.fixture(), wednesday, weekend], "an index the list does not have adds the rule")
    }

    @Test func aRuleIsRemovedByItsIndexAndTheListTakesFourteen() {
        var draft = CoachDraft.fixture()
        let saturday = WeeklyHours.fixture(days: [6], from: 9, to: 13)
        draft.put(saturday, at: nil)

        draft.removeRule(at: 5)
        #expect(draft.weeklyHours.count == 2)
        draft.removeRule(at: 0)
        #expect(draft.weeklyHours == [saturday] && draft.canAddRule)
        draft.removeRule(at: 0)
        #expect(draft.weeklyHours.isEmpty && draft.issues.isEmpty, "a coach may keep no general hours")

        draft.weeklyHours = Array(repeating: .fixture(), count: AppConfig.Coaches.maxWeeklyRules)
        #expect(!draft.canAddRule)
    }
}

/// General hours kept as the fewest rules that say the same: what the coach's list shows is what a day gets.
@MainActor
struct WeeklyHoursNormalizedTests {
    @Test func theSameHoursOnDifferentDaysJoinIntoOneRule() {
        let rules: [WeeklyHours] = [.fixture(days: [3]), .fixture(days: [1]), .fixture(days: [2, 1])]
        #expect(rules.normalized == [.fixture(days: [1, 2, 3])])
        #expect([WeeklyHours]().normalized.isEmpty)
    }

    @Test func overlappingAndTouchingRulesOnADayMerge() {
        let rules: [WeeklyHours] = [.fixture(days: [1], from: 9, to: 12), .fixture(days: [1], from: 11, to: 14),
                                    .fixture(days: [1], from: 14, to: 16)]
        #expect(rules.normalized == [.fixture(days: [1], from: 9, to: 16)])
    }

    /// A longer Monday beside the working week reads back as what each day gets.
    @Test func aLongerDayLeavesTheRuleItShared() {
        let rules: [WeeklyHours] = [.fixture(days: [1, 2, 3, 4, 5], from: 8, to: 17), .fixture(days: [1], from: 16, to: 20)]
        #expect(rules.normalized == [.fixture(days: [1], from: 8, to: 20), .fixture(days: [2, 3, 4, 5], from: 8, to: 17)])
    }

    @Test func rulesAreOrderedByTheirFirstWeekdayThenTheirStart() {
        let rules: [WeeklyHours] = [.fixture(days: [2, 4], from: 18, to: 20), .fixture(days: [1, 2], from: 12, to: 13),
                                    .fixture(days: [1], from: 7, to: 8)]
        let ordered: [WeeklyHours] = [.fixture(days: [1], from: 7, to: 8), .fixture(days: [1, 2], from: 12, to: 13),
                                      .fixture(days: [2, 4], from: 18, to: 20)]
        #expect(rules.normalized == ordered)
    }

    /// A rule the backend would refuse (hours that end before they start, a weekday that is none, a time off the
    /// half-hour grid) is dropped, and what is left is already in its final form.
    @Test func anInvalidRuleIsDroppedAndNormalizingAgainChangesNothing() {
        let offGrid = WeeklyHours(days: [3], from: ClockTime(hour: 18, minute: 15), to: ClockTime(hour: 19))
        let rules: [WeeklyHours] = [.fixture(days: [1, 2, 3, 4, 5], from: 8, to: 17), .fixture(days: [1], from: 16, to: 20),
                                    .fixture(days: [2], from: 21, to: 17), .fixture(days: [9], from: 9, to: 10), offGrid]

        let once = rules.normalized

        #expect(once == [.fixture(days: [1], from: 8, to: 20), .fixture(days: [2, 3, 4, 5], from: 8, to: 17)])
        #expect(once.normalized == once && once.allSatisfy(\.isValid))
    }
}
