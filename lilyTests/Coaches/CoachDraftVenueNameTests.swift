import Foundation
import Testing
@testable import lily

/// Who names a coach's venue: a tapped venue does, unless the coach typed the name in this draft; a town or a
/// district takes back only the name an earlier suggestion gave.
@MainActor
struct CoachDraftVenueNameTests {
    private static let spot = Coordinate(latitude: 54.352, longitude: 18.6466)
    private static let nudged = Coordinate(latitude: 54.3523, longitude: 18.6469)
    private static let club = PlaceSuggestion(title: "Tennis Club Tiergarten", subtitle: nil, coordinate: spot, isVenue: true)
    private static let otherClub = PlaceSuggestion(title: "Padel Club Wrzeszcz",
                                                   subtitle: nil,
                                                   coordinate: Coordinate(latitude: 54.38, longitude: 18.61),
                                                   isVenue: true)
    private static let district = PlaceSuggestion(title: "Wrzeszcz", subtitle: nil, coordinate: AppConfig.Location.mockCenter)
    private static let door = "Clubhouse door, court 3"

    /// The draft of a coach stored at the club with `door` for its meeting point.
    private static func storedWithADoor() -> CoachDraft {
        var draft = CoachDraft(coach: .fixture(weeklyHours: [.fixture()]))
        draft.meetingPoint = door
        return CoachDraft(coach: Coach.fixture().saving(draft, at: AppConfig.Location.mockCenter))
    }

    /// A coach stored at one club changes clubs: the tapped venue is the new spot and the venue's new name,
    /// since the stored name was not typed here.
    @Test func aTappedVenueRenamesTheStoredVenue() {
        let stored = CoachDraft(coach: .fixture(weeklyHours: [.fixture()]))
        #expect(stored.venueName == "Tennis Club Tiergarten" && !stored.venueNameIsTyped)

        var moved = stored
        moved.pickArea(Self.otherClub)

        #expect(moved.venueName == "Padel Club Wrzeszcz" && moved.coordinate == Self.otherClub.coordinate)
        #expect(moved.issues.isEmpty && !moved.hasSameContent(as: stored) && !moved.venueNameIsTyped)
    }

    /// The stored meeting point says where to meet at the stored venue: a tapped venue that renames the venue
    /// clears it, so the new club is never stored with the old club's door. The same venue tapped again
    /// renames nothing and clears nothing.
    @Test func aTappedVenueClearsTheMeetingPointOfTheVenueItReplaced() {
        let stored = Self.storedWithADoor()
        #expect(stored.meetingPoint == Self.door && !stored.meetingPointIsTyped && stored.issues.isEmpty)

        var same = stored
        same.pickArea(Self.club)
        #expect(same.venueName == "Tennis Club Tiergarten" && same.meetingPoint == Self.door)

        var moved = stored
        moved.pickArea(Self.otherClub)
        #expect(moved.venueName == "Padel Club Wrzeszcz" && moved.meetingPoint.isEmpty && moved.trimmedMeetingPoint == nil)
        #expect(moved.issues.isEmpty && !moved.hasSameContent(as: stored))
        let saved = Coach.fixture().saving(moved, at: Self.otherClub.coordinate)
        #expect(saved.venueName == "Padel Club Wrzeszcz" && saved.meetingPoint == nil, "nothing of the old club is stored")
    }

    /// A meeting point typed in this draft is the coach's word about the place they are choosing: it stays
    /// when a tapped venue renames the venue, for a stored coach and in the flow. Typed back to the stored
    /// words, it is the stored venue's again.
    @Test func aMeetingPointTypedInThisDraftStaysWhenATappedVenueRenamesTheVenue() {
        var edited = Self.storedWithADoor()
        edited.meetingPoint = "Gate B, court 2"
        #expect(edited.meetingPointIsTyped)
        edited.pickArea(Self.otherClub)
        #expect(edited.venueName == "Padel Club Wrzeszcz" && edited.meetingPoint == "Gate B, court 2")

        edited.meetingPoint = " \(Self.door) "
        #expect(!edited.meetingPointIsTyped)
        edited.pickArea(Self.club)
        #expect(edited.venueName == "Tennis Club Tiergarten" && edited.meetingPoint.isEmpty)

        var new = CoachDraft.fixture(coordinate: nil)
        new.venueName = ""
        new.pickArea(Self.club)
        new.meetingPoint = "By the bar"
        new.pickArea(Self.otherClub)
        #expect(new.venueName == "Padel Club Wrzeszcz" && new.meetingPoint == "By the bar" && new.issues.isEmpty)

        var named = Self.storedWithADoor()
        named.venueName = "Tennis Club Tiergarten, the far courts"
        named.pickArea(Self.otherClub)
        #expect(named.meetingPoint == Self.door, "a venue the coach named is not renamed, and keeps its door")
    }

    /// A town never clears a stored name or a typed one: the venue stays named and waits for a spot of its own.
    @Test func aTownNeverClearsAStoredOrATypedVenue() {
        let stored = CoachDraft(coach: .fixture(weeklyHours: [.fixture()]))

        var widened = stored
        widened.pickArea(Self.district)
        #expect(widened.venueName == "Tennis Club Tiergarten" && widened.issues == [.venueSpotNotSet])

        var typed = stored
        typed.venueName = "Tennis Club Tiergarten, the far courts"
        #expect(typed.venueNameIsTyped)
        typed.pickArea(Self.district)
        #expect(typed.venueName == "Tennis Club Tiergarten, the far courts" && typed.issues == [.venueSpotNotSet])
        typed.pickArea(Self.otherClub)
        #expect(typed.venueName == "Tennis Club Tiergarten, the far courts", "typed here, it is the coach's")
        #expect(typed.coordinate == Self.otherClub.coordinate && typed.issues.isEmpty)
    }

    /// In the flow: the name a tapped venue gave goes with the next venue, also after the pin was nudged on the
    /// map in between, which is where the name used to stay behind.
    @Test func aSuggestedVenueNameFollowsTheNextVenueAfterANudgeOnTheMap() {
        var draft = CoachDraft.fixture(coordinate: nil)
        draft.venueName = ""

        draft.pickArea(Self.club)
        draft.area.pickSpot(Self.nudged)
        #expect(draft.venueName == "Tennis Club Tiergarten" && draft.area.suggestedName == nil && draft.issues.isEmpty)

        draft.pickArea(Self.otherClub)
        #expect(draft.venueName == "Padel Club Wrzeszcz" && draft.coordinate == Self.otherClub.coordinate)

        draft.pickArea(Self.district)
        #expect(draft.venueName.isEmpty && draft.issues.isEmpty, "a town takes back the name a suggestion gave")
    }

    /// Who gave the venue its name never reaches the wire, so it is nothing to save and nothing to compare.
    @Test func whoNamedTheVenueIsNoContent() throws {
        let stored = CoachDraft(coach: .fixture(weeklyHours: [.fixture()]))
        var retyped = CoachDraft.fixture()
        retyped.displayName = ""
        retyped.headline = stored.headline
        retyped.about = stored.about
        retyped.offers = stored.offers
        retyped.venueName = "Tennis Club Tiergarten"

        #expect(retyped != stored && retyped.venueNameIsTyped && retyped.hasSameContent(as: stored))
        let sent = try #require(SaveCoachPayload(draft: retyped))
        #expect(sent.locationName == "Tennis Club Tiergarten")
    }
}
