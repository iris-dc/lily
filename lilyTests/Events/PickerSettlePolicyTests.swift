import Foundation
import Testing
@testable import lily

@MainActor
struct PickerSettlePolicyTests {
    private let spot = Coordinate(latitude: 52.52, longitude: 13.405)
    /// The settle the map's own arrival produces for `spot` on the simulator: 6.5 cm away.
    private let arrivalNudge = Coordinate(latitude: 52.520000582795696, longitude: 13.405000000000005)
    /// One point of drag at the picker's 1.5 km span, about 4.4 m.
    private let oneDragPoint = Coordinate(latitude: 52.52004, longitude: 13.405)

    /// What the wizard's map reports while it arrives over a proposed position, before its frame has its room:
    /// a point under the pin 1.8 km from where the camera stands.
    private let arrivalGlitch = Coordinate(latitude: 52.536075, longitude: 13.405)

    @Test func openingThePickerOnAChosenSpotKeepsIt() {
        #expect(!PickerSettlePolicy.isAChoice(arrivalNudge, current: spot, movedByUser: false))
    }

    @Test func aDragMovesTheSpot() {
        #expect(PickerSettlePolicy.isAChoice(oneDragPoint, current: spot, movedByUser: true))
    }

    @Test func theMapsOwnArrivalIsNoChoiceHoweverFarItSettles() {
        #expect(spot.distance(to: arrivalGlitch) > 1_700)
        #expect(!PickerSettlePolicy.isAChoice(arrivalGlitch, current: spot, movedByUser: false))
        #expect(!PickerSettlePolicy.isAChoice(spot, current: arrivalGlitch, movedByUser: false))
    }

    @Test func aPickerWithoutASpotTakesOnlyWhatThePersonMoved() {
        #expect(!PickerSettlePolicy.isAChoice(spot, current: nil, movedByUser: false))
        #expect(PickerSettlePolicy.isAChoice(spot, current: nil, movedByUser: true))
    }

    @Test func aMoveBelowTheMapsPrecisionIsNoChoice() {
        #expect(!PickerSettlePolicy.isAChoice(arrivalNudge, current: spot, movedByUser: true))
    }

    @Test func aMoveAtTheToleranceCountsAndJustUnderDoesNot() {
        let move = spot.distance(to: oneDragPoint)
        let justUnder = move + 0.001

        #expect(PickerSettlePolicy.isAChoice(oneDragPoint, current: spot, movedByUser: true, minimumMoveMeters: move))
        #expect(!PickerSettlePolicy.isAChoice(oneDragPoint, current: spot, movedByUser: true, minimumMoveMeters: justUnder))
    }

    @Test func doneOverAProposalConfirmsTheSpotThePinStandsOn() {
        #expect(PickerSettlePolicy.spotConfirmedByDone(underPin: arrivalNudge, proposal: spot) == arrivalNudge)
    }

    @Test func doneOverAMapThePersonNeverMovedConfirmsTheProposalItOpenedOn() {
        #expect(PickerSettlePolicy.spotConfirmedByDone(underPin: nil, proposal: spot) == spot)
    }

    @Test func doneOverADraftWithoutASpotConfirmsNothing() {
        #expect(PickerSettlePolicy.spotConfirmedByDone(underPin: spot, proposal: nil) == nil)
        #expect(PickerSettlePolicy.spotConfirmedByDone(underPin: nil, proposal: nil) == nil)
    }

    /// The wizard's case: the position was proposed, the map opened on it and was left alone, and Done is the
    /// answer "here".
    @Test func aProposalConfirmedByDoneIsTheUsersChoice() {
        let now = Date.now
        var draft = EventDraft(startsAt: now.addingTimeInterval(AppConfig.Events.Creation.defaultStartOffset))
        draft.coordinate = spot
        #expect(draft.issues(now: now).contains(.placeNotChosen))

        draft.pickSpot(PickerSettlePolicy.spotConfirmedByDone(underPin: nil, proposal: draft.coordinate))

        #expect(draft.placeChosen)
        #expect(draft.coordinate == spot)
        #expect(!draft.issues(now: now).contains(.placeNotChosen))
    }
}
