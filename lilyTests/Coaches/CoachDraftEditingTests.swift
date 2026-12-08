import Foundation
import Testing
@testable import lily

/// The edits the coach's screens make to a draft: the place as chosen or merely proposed, the sports' bubbles, the
/// offers list and the weekly rules.
@MainActor
struct CoachDraftEditingTests {
    private static let spot = Coordinate(latitude: 54.352, longitude: 18.6466)

    /// A draft that is valid but for its spot, which is only a proposal under a typed name: how the wizard's
    /// prepare leaves one.
    private static func proposed() -> CoachDraft {
        var draft = CoachDraft.fixture(coordinate: nil)
        draft.coordinate = AppConfig.Location.mockCenter
        return draft
    }

    /// Typed text alone never names a place: the spot must be the coach's own choice.
    @Test func aTypedNameBesideAProposedSpotIsNotAChosenPlace() {
        var draft = Self.proposed()
        #expect(draft.issues == [.placeNotChosen] && !draft.placeChosen)

        draft.locationName = "  "
        #expect(draft.issues == [.placeNameMissing], "without a name there is nothing to have chosen")

        draft = .fixture(coordinate: nil)
        #expect(draft.issues == [.coordinateMissing], "no spot at all is its own issue")
    }

    @Test func aTappedSuggestionChoosesThePlaceUntilItsNameIsReworded() {
        var draft = Self.proposed()

        draft.apply(PlaceSuggestion(title: "Tennis Club Tiergarten", subtitle: "Berlin", coordinate: Self.spot))
        #expect(draft.issues.isEmpty && draft.locationName == "Tennis Club Tiergarten" && draft.coordinate == Self.spot)
        #expect(draft.placeChosen && !draft.spotPickedOnMap)

        draft.locationName = "Tennis Club Tiergarten, the far courts"
        #expect(draft.issues == [.placeNotChosen], "the suggestion no longer names the field")
    }

    @Test func aSpotSetOnTheMapChoosesThePlaceWhateverTheNameSays() {
        var draft = Self.proposed()

        draft.pickSpot(Self.spot)
        draft.locationName = "Behind the clubhouse"
        #expect(draft.issues.isEmpty && draft.spotPickedOnMap && draft.coordinate == Self.spot)

        draft.pickSpot(nil)
        #expect(draft.issues == [.coordinateMissing] && !draft.spotPickedOnMap, "nothing cannot be a chosen spot")
    }

    /// A stored coach's spot is their own choice, so an edit starts valid and a reworded name keeps the spot.
    @Test func aStoredCoachsPlaceReadsAsChosen() {
        var draft = CoachDraft(coach: .fixture(weeklyHours: [.fixture()]))
        #expect(draft.issues.isEmpty && draft.spotPickedOnMap && draft.suggestedName == nil)

        draft.locationName = "Tiergarten, the far courts"
        #expect(draft.issues.isEmpty && draft.coordinate == AppConfig.Location.mockCenter)
    }

    /// A flow that proposes the device's position has not been edited by it; a choice of the user's has.
    @Test func aProposedSpotAloneIsNoEditOfTheUsers() {
        let pristine = CoachDraft(timeZone: CoachTime.berlin)
        var draft = pristine

        draft.coordinate = AppConfig.Location.mockCenter
        #expect(!draft.isUserEdit(since: pristine))
        draft.apply(PlaceSuggestion(title: "Tennis Club Tiergarten", subtitle: nil, coordinate: Self.spot))
        #expect(draft.isUserEdit(since: pristine))

        var typed = pristine
        typed.coordinate = AppConfig.Location.mockCenter
        typed.headline = "Club coach"
        #expect(typed.isUserEdit(since: pristine))
    }

    /// The line under the address travels after a comma, and counts against the length the backend takes.
    @Test func theDetailLineJoinsTheNameOnTheWire() {
        var draft = CoachDraft.fixture()
        draft.locationDetail = " Court 3 "
        #expect(draft.composedLocationName == "Tennisplätze Monbijoupark, Court 3" && draft.issues.isEmpty)
        #expect(draft.trimmedLocationName == "Tennisplätze Monbijoupark")
        #expect(SaveCoachPayload(draft: draft)?.locationName == "Tennisplätze Monbijoupark, Court 3")

        draft.locationName = String(repeating: "c", count: 115)
        #expect(draft.issues == [.placeNameTooLong], "115 units and the detail's nine pass the 120 a name may have")
        draft.locationDetail = ""
        #expect(draft.issues.isEmpty)
    }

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

    /// The place bookkeeping never reaches the wire, so it alone is nothing to save.
    @Test func aDraftBroughtBackToTheStoredCoachHasTheSameContent() {
        let stored = CoachDraft(coach: .fixture(weeklyHours: [.fixture()]))
        var edited = stored

        edited.apply(PlaceSuggestion(title: stored.locationName, subtitle: nil, coordinate: AppConfig.Location.mockCenter))
        #expect(edited != stored && edited.hasSameContent(as: stored))

        edited.locationDetail = "Court 3"
        #expect(!edited.hasSameContent(as: stored))
        edited.locationDetail = ""
        edited.listed = false
        #expect(!edited.hasSameContent(as: stored))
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
