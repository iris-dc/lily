import Foundation
import Testing
@testable import lily

/// Where a coach works, as the draft keeps it: an area every coach chooses, a venue they may name over a spot
/// that was chosen as a venue's, and a meeting point that goes only with a venue.
@MainActor
struct CoachDraftPlaceTests {
    private static let spot = Coordinate(latitude: 54.352, longitude: 18.6466)
    private static let club = PlaceSuggestion(title: "Tennis Club Tiergarten", subtitle: nil, coordinate: spot, isVenue: true)
    private static let district = PlaceSuggestion(title: "Wrzeszcz", subtitle: nil, coordinate: AppConfig.Location.mockCenter)

    /// A draft that is valid but for its area: no venue, and a spot the flow only proposed, as the wizard's
    /// prepare leaves one.
    private static func proposed() -> CoachDraft {
        var draft = CoachDraft.fixture(coordinate: nil)
        draft.venueName = ""
        draft.area.coordinate = AppConfig.Location.mockCenter
        return draft
    }

    /// The area is required and the coach's own choice; no venue is asked for.
    @Test func aProposedSpotIsNoAreaAndAChosenOneIsAWholePlace() {
        var draft = Self.proposed()
        #expect(draft.issues == [.placeNotChosen] && draft.areaIssues == [.placeNotChosen] && !draft.area.isChosen)

        draft.area.coordinate = nil
        #expect(draft.issues == [.coordinateMissing], "no spot at all is its own issue")

        draft.area.pickSpot(Self.spot)
        #expect(draft.issues.isEmpty && draft.trimmedVenueName == nil, "an area alone is a whole place")
    }

    @Test func aTappedSuggestionIsTheAreaUntilOtherWordsLookForAnother() {
        var draft = Self.proposed()

        draft.pickArea(Self.district)
        #expect(draft.issues.isEmpty && draft.coordinate == AppConfig.Location.mockCenter && draft.area.isChosen)
        #expect(draft.area.locationName == "Wrzeszcz" && !draft.area.spotPickedOnMap && draft.venueName.isEmpty)

        draft.area.locationName = "Wrzeszcz Gor"
        #expect(draft.issues == [.placeNotChosen], "the words look for another spot")
        draft.area.locationName = "  "
        #expect(draft.issues.isEmpty, "a cleared field leaves the area that was picked")
    }

    @Test func aSpotSetOnTheMapIsTheAreaWhateverTheFieldSays() {
        var draft = Self.proposed()

        draft.area.pickSpot(Self.spot)
        draft.area.locationName = "Somewhere else"
        #expect(draft.issues.isEmpty && draft.area.spotPickedOnMap && draft.coordinate == Self.spot)

        draft.area.pickSpot(nil)
        #expect(draft.issues == [.coordinateMissing] && !draft.area.spotPickedOnMap, "nothing cannot be a chosen spot")
    }

    /// A stored coach's spot is their own choice, with a venue or without one, and the search field starts empty.
    /// Only a spot stored with a venue is a venue's.
    @Test func aStoredCoachsAreaReadsAsChosen() {
        let draft = CoachDraft(coach: .fixture(weeklyHours: [.fixture()]))
        #expect(draft.issues.isEmpty && draft.area.isChosen && draft.area.locationName.isEmpty)
        #expect(draft.venueName == "Tennis Club Tiergarten" && draft.coordinate == AppConfig.Location.mockCenter)
        #expect(draft.area.pinsVenue && !draft.area.spotPickedOnMap, "stored, not set on the map here")

        let free = CoachDraft(coach: .fixture(venueName: nil, weeklyHours: [.fixture()]))
        #expect(free.issues.isEmpty && free.venueName.isEmpty && free.area.isChosen && !free.area.pinsVenue)
    }

    /// The walk the place page invites: a town from the suggestions is the area, and a venue typed over it has
    /// no spot of its own. The draft is held on the place page until one is set on the map, or the venue goes.
    @Test func aVenueTypedOverATownsSpotWaitsForASpotOfItsOwn() {
        var draft = Self.proposed()
        draft.pickArea(Self.district)
        #expect(draft.issues.isEmpty && !draft.area.pinsVenue, "a town is an area, and no place to send anybody to")

        draft.venueName = "My court behind the school"
        #expect(draft.issues == [.venueSpotNotSet] && draft.venueSpotIssues == [.venueSpotNotSet])
        #expect(draft.areaIssues.isEmpty && draft.venueIssues.isEmpty, "the area is chosen and the name is fine")
        #expect(CoachWizardStep.owning(.venueSpotNotSet) == .place)
        #expect(AppBranding.Coaches.Become.message(for: .venueSpotNotSet) == AppBranding.Coaches.Place.venueSpotNotSet)

        draft.area.pickSpot(Self.spot)
        #expect(draft.issues.isEmpty && draft.area.pinsVenue && draft.coordinate == Self.spot)

        draft.pickArea(Self.district)
        #expect(draft.venueName == "My court behind the school" && draft.issues == [.venueSpotNotSet],
                "a town tapped afterwards moves the area, and the venue waits again")
        draft.venueName = "  "
        #expect(draft.issues.isEmpty, "without a venue the area is a whole place")
    }

    /// A coach stored without a venue has the centre of an area for a spot, kept coarse as the backend keeps it.
    /// A venue named later is held until its spot is set: on the map, or by a venue tapped in the suggestions.
    @Test func aVenueNamedByACoachStoredWithoutOneWaitsForItsSpot() {
        var free = CoachDraft.fixture(coordinate: Self.spot)
        free.venueName = ""
        let stored = Coach.fixture(venueName: nil).saving(free, at: Self.spot)
        #expect(stored.coordinate == Coordinate(latitude: 54.35, longitude: 18.65), "not the spot that was set")

        var draft = CoachDraft(coach: stored)
        #expect(draft.issues.isEmpty && draft.area.isChosen && !draft.area.pinsVenue)
        draft.venueName = "My court behind the school"
        #expect(draft.issues == [.venueSpotNotSet], "nothing would ask for the venue's spot again")
        draft.area.locationName = "Tennis"
        #expect(draft.issues == [.venueSpotNotSet], "words typed to find a place move nothing")

        var onTheMap = draft
        onTheMap.area.pickSpot(Self.spot)
        #expect(onTheMap.issues.isEmpty && onTheMap.coordinate == Self.spot && onTheMap.area.pinsVenue)

        var tapped = draft
        tapped.pickArea(Self.club)
        #expect(tapped.issues.isEmpty && tapped.coordinate == Self.spot, "a tapped venue's spot is a venue's")
        #expect(tapped.venueName == "My court behind the school", "under the name the coach typed")
    }

    /// A suggestion that is a venue names it, and the next one takes that name back; what the coach typed or
    /// cleared themselves stays as they left it.
    @Test func aPickedVenueNamesTheVenueAndTheCoachsOwnWordsStay() {
        var draft = Self.proposed()

        draft.pickArea(Self.club)
        #expect(draft.venueName == "Tennis Club Tiergarten" && draft.coordinate == Self.spot && draft.issues.isEmpty)
        draft.pickArea(Self.district)
        #expect(draft.venueName.isEmpty, "the name the first pick gave goes with it")

        draft.pickArea(Self.club)
        draft.venueName = ""
        #expect(draft.issues.isEmpty && draft.trimmedVenueName == nil, "a prefilled venue can be cleared")

        draft.venueName = "My court behind the school"
        draft.pickArea(Self.club)
        #expect(draft.venueName == "My court behind the school", "a venue the coach typed is theirs")
    }

    /// The venue's name travels trimmed, is left off the wire when blank, and is as long as the backend takes.
    @Test func theVenueIsOptionalTrimmedAndLimited() throws {
        var draft = CoachDraft.fixture()
        draft.venueName = "  Tennisplätze Monbijoupark "
        let named = try #require(SaveCoachPayload(draft: draft))
        #expect(draft.issues.isEmpty && named.locationName == "Tennisplätze Monbijoupark")

        draft.venueName = String(repeating: "c", count: 121)
        #expect(draft.issues == [.placeNameTooLong] && draft.venueIssues == [.placeNameTooLong] && draft.areaIssues.isEmpty)
        draft.venueName = String(repeating: "c", count: 120)
        #expect(draft.issues.isEmpty)

        draft.venueName = "   "
        let bare = try #require(SaveCoachPayload(draft: draft))
        #expect(draft.issues.isEmpty && draft.trimmedVenueName == nil && bare.locationName == nil)
        #expect(bare.latitude == AppConfig.Location.mockCenter.latitude, "the spot is sent with or without a venue")
    }

    /// A flow that proposes the device's position has not been edited by it; a choice of the user's has.
    @Test func aProposedSpotAloneIsNoEditOfTheUsers() {
        let pristine = CoachDraft(timeZone: CoachTime.berlin)
        var draft = pristine

        draft.area.coordinate = AppConfig.Location.mockCenter
        #expect(!draft.isUserEdit(since: pristine))
        draft.pickArea(Self.club)
        #expect(draft.isUserEdit(since: pristine))

        var typed = pristine
        typed.area.coordinate = AppConfig.Location.mockCenter
        typed.venueName = "Tennisplätze Monbijoupark"
        #expect(typed.isUserEdit(since: pristine), "a venue typed beside a proposed spot is the user's")
    }

    /// What never reaches the wire is nothing to save: how the spot was found, and a meeting point beside no venue.
    @Test func aDraftBroughtBackToTheStoredCoachHasTheSameContent() {
        let stored = CoachDraft(coach: .fixture(weeklyHours: [.fixture()]))
        var edited = stored

        edited.pickArea(PlaceSuggestion(title: "Tiergarten", subtitle: nil, coordinate: AppConfig.Location.mockCenter))
        #expect(edited != stored && edited.hasSameContent(as: stored), "the same spot, found another way")

        edited.area.pickSpot(Self.spot)
        #expect(!edited.hasSameContent(as: stored), "another spot is another area")
        edited = stored
        edited.venueName = "Tennis Club Tiergarten, the far courts"
        #expect(!edited.hasSameContent(as: stored))
        edited = stored
        edited.listed = false
        #expect(!edited.hasSameContent(as: stored))

        let free = CoachDraft(coach: .fixture(venueName: nil, weeklyHours: [.fixture()]))
        var typed = free
        typed.meetingPoint = "Clubhouse door"
        #expect(typed.hasSameContent(as: free), "a meeting point beside no venue is not sent")
    }
}
