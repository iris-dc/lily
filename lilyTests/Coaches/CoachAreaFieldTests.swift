import Foundation
import Testing
@testable import lily

/// The area's search field on the coach's screens. It holds no content of its own: once the area is chosen it
/// reads what the area is called, so it never stands empty over an area that is set; what is typed there looks
/// for another, and with the search over it reads the area again. None of it is an edit of the coach's.
@MainActor
struct CoachAreaFieldTests {
    private static let spot = Coordinate(latitude: 54.352, longitude: 18.6466)
    private static let nameless = Coordinate(latitude: 54.6, longitude: 18.9)
    private static let district = PlaceSuggestion(title: "Wrzeszcz",
                                                  subtitle: nil,
                                                  coordinate: Coordinate(latitude: 54.3721, longitude: 18.6383))

    private static let club = PlaceSuggestion(title: "Padel Club Wrzeszcz",
                                              subtitle: nil,
                                              coordinate: Coordinate(latitude: 54.38, longitude: 18.61),
                                              isVenue: true)
    private static let farClub = PlaceSuggestion(title: "Tennis Club Sopot",
                                                 subtitle: nil,
                                                 coordinate: Coordinate(latitude: 54.44, longitude: 18.56),
                                                 isVenue: true)

    private let harness = CoachHarness()
    private let geocoder = FakeGeocodingService()
    private var repository: FakeMyCoachRepository { harness.ownCoach }

    /// The editor of a caller who is a coach already, stored at a venue.
    private func makeCoachEditor() async -> CoachProfileEditor {
        repository.stored = Coach.fixture(id: TestFixtures.user.id, weeklyHours: [.fixture()])
        let store = harness.makeMyCoachStore()
        await store.reload()
        return harness.makeEditor(store: store, geocoder: geocoder)
    }

    /// The editor of someone who is no coach yet, with every page filled in but the place.
    private func makeNewEditor() -> CoachProfileEditor {
        let editor = harness.makeEditor(store: harness.makeMyCoachStore(), geocoder: geocoder)
        var draft = CoachDraft.fixture(coordinate: nil)
        draft.venueName = ""
        editor.draft = draft
        return editor
    }

    /// A coach's own page: the field reads the stored area's name once the device has named it, which is
    /// nothing to save and nothing to search for, and it still reads it after a save.
    @Test func aStoredCoachsFieldReadsTheAreasNameAndThatIsNoEdit() async {
        geocoder.localityResult = "Berlin"
        let editor = await makeCoachEditor()

        await editor.nameArea()

        #expect(editor.draft.area.locationName == "Berlin" && editor.areaName == "Berlin")
        #expect(!editor.hasChanges && !editor.canSave && editor.areaSearchQuery == nil)
        #expect(editor.draft.area.isChosen && editor.draft.area.pinsVenue && editor.draft.issues.isEmpty)

        editor.draft.headline = "Tennis for everyone"
        let saved = await editor.save()
        #expect(saved.coach?.headline == "Tennis for everyone" && !editor.hasChanges)
        #expect(editor.draft.area.locationName == "Berlin", "the stored coach takes the draft's place under the same name")
    }

    /// A draft that reads as the stored coach still does after the name was filled in, so a fresher coach is
    /// still adopted.
    @Test func aFilledNameLeavesTheDraftAsStoredSoAFresherCoachIsAdopted() async {
        geocoder.localityResult = "Berlin"
        let clock = DateClock()
        let own = Coach.fixture(id: TestFixtures.user.id, weeklyHours: [.fixture()])
        repository.stored = own
        let store = harness.makeMyCoachStore(now: { clock.now })
        await store.reload()
        let editor = harness.makeEditor(store: store, geocoder: geocoder)
        await editor.nameArea()

        var elsewhere = CoachDraft(coach: own)
        elsewhere.headline = "Tennis for everyone"
        repository.stored = own.saving(elsewhere, at: own.coordinate)
        clock.advance(by: AppConfig.Lists.staleAfter)
        await editor.prepare()

        #expect(editor.draft.headline == "Tennis for everyone" && !editor.hasChanges)
        #expect(editor.draft.area.locationName == "Berlin")
    }

    /// Typing looks for another area and moves nothing; with the search over, the field reads the area again,
    /// also after it was cleared.
    @Test func typingSearchesAndTheFieldReadsTheAreaAgainOnceTheSearchIsOver() async {
        geocoder.localityResult = "Berlin"
        let editor = await makeCoachEditor()
        await editor.nameArea()

        editor.draft.area.locationName = "Gda"
        #expect(editor.areaSearchQuery == "Gda" && editor.draft.area.isChosen && !editor.hasChanges)
        editor.settleAreaSearch()
        #expect(editor.draft.area.locationName == "Berlin" && !editor.hasChanges)

        editor.draft.area.locationName = ""
        editor.settleAreaSearch()
        #expect(editor.draft.area.locationName == "Berlin", "never empty over an area that is set")
    }

    /// A tapped place's own name stands in the field, the town it lies in on the row. Cleared, the name comes
    /// back with the search over; edited, the words stay, since the page is asking for a choice again.
    @Test func aTappedPlacesOwnNameStandsInTheField() async {
        geocoder.localityResult = "Gdańsk"
        let editor = makeNewEditor()

        editor.draft.pickArea(Self.district)
        await editor.nameArea()
        #expect(editor.draft.area.locationName == "Wrzeszcz" && editor.areaName == "Gdańsk")
        #expect(editor.areaSearchQuery == nil, "a tapped place is not searched for again")

        editor.draft.area.locationName = ""
        editor.settleAreaSearch()
        #expect(editor.draft.area.locationName == "Wrzeszcz" && editor.draft.area.isChosen)

        editor.draft.area.locationName = "Wrzeszcz Gor"
        editor.settleAreaSearch()
        #expect(editor.draft.area.locationName == "Wrzeszcz Gor" && editor.draft.areaIssues == [.placeNotChosen])
    }

    /// The field follows the map: the name of a place tapped before gives way to the name of the spot set on
    /// the map, a spot nobody names leaves the field empty, and what is typed while a name is awaited stays.
    @Test func aSpotSetOnTheMapPutsItsAreasNameInTheField() async {
        geocoder.localityResult = "Gdańsk"
        let editor = makeNewEditor()
        await editor.nameArea()
        #expect(editor.draft.area.locationName.isEmpty && geocoder.localityCoordinates.isEmpty, "no area yet, no name")

        editor.draft.pickArea(Self.district)
        await editor.nameArea()
        editor.draft.area.pickSpot(Self.spot)
        geocoder.localityResult = "Sopot"
        await editor.nameArea()
        #expect(editor.draft.area.locationName == "Sopot" && editor.areaName == "Sopot" && editor.draft.issues.isEmpty)

        editor.draft.area.pickSpot(Self.nameless)
        geocoder.localityResult = nil
        await editor.nameArea()
        #expect(editor.draft.area.locationName.isEmpty && editor.areaName == nil, "the last spot's name is not said of this one")

        editor.draft.area.pickSpot(Self.spot)
        geocoder.localityResult = "Sopot"
        geocoder.whileLocalityIsAsked = { editor.draft.area.locationName = "Gdy" }
        await editor.nameArea()
        #expect(editor.draft.area.locationName == "Gdy" && editor.areaName == "Sopot", "typed meanwhile, it stays")
        geocoder.whileLocalityIsAsked = nil
        editor.settleAreaSearch()
        #expect(editor.draft.area.locationName == "Sopot")
    }

    /// A coach at a venue taps a venue in another town and saves before the new spot's name has answered. The
    /// stored coach's field stands under the last area's name, as the row does, only until the answer comes:
    /// then both say the new town. A geocoder that could not be asked leaves neither under the last one's.
    @Test func aSaveThatAnswersBeforeTheGeocoderDoesNotLeaveTheLastAreasNameInTheField() async throws {
        geocoder.localityResult = "Berlin"
        let editor = await makeCoachEditor()
        await editor.nameArea()

        editor.draft.pickArea(Self.club)
        geocoder.localityResult = "Gdańsk"
        geocoder.whileLocalityIsAsked = { _ = await editor.save() }
        await editor.nameArea()

        let stored = try #require(repository.savedDrafts.last)
        #expect(stored.coordinate == Self.club.coordinate && stored.venueName == "Padel Club Wrzeszcz")
        #expect(editor.areaName == "Gdańsk" && editor.draft.area.locationName == "Gdańsk", "the field follows the row")
        #expect(!editor.hasChanges && editor.draft.area.suggestedName == nil, "over the stored coach's draft")

        editor.draft.pickArea(Self.farClub)
        geocoder.localityError = AppError.network
        await editor.nameArea()
        #expect(repository.savedDrafts.count == 2 && editor.draft.coordinate == Self.farClub.coordinate)
        #expect(editor.areaName == nil && editor.draft.area.locationName.isEmpty, "no name rather than the last spot's")
    }

    /// The two insets a page's loose words may take, and nothing of who takes them: that every heading, marker
    /// and line of the coach profile page stands on one edge is measured on the rendered page, by the UI walk
    /// of the area's field.
    @Test func aDetailPagesWordsAreInsetAsASectionsTitleAndAFlowStepsAreNot() {
        #expect(CoachFieldsEdge.flowStep.inset == 0)
        #expect(CoachFieldsEdge.detailPage.inset == DesignTokens.Spacing.xs)
    }
}
