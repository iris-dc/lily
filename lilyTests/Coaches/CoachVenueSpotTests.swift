import Foundation
import Testing
@testable import lily

/// A venue's name is stored only with a spot that was chosen as that venue's: while the draft names a venue over
/// an area's spot, the flow's place page holds Next and the coach profile page holds Save. And the area's row
/// keeps its name over a save that brings the spot back coarser.
@MainActor
struct CoachVenueSpotTests {
    private static let spot = Coordinate(latitude: 54.352, longitude: 18.6466)
    private static let town = PlaceSuggestion(title: "Gdańsk",
                                              subtitle: nil,
                                              coordinate: Coordinate(latitude: 54.3721, longitude: 18.6383))

    private let flow = CoachWizardHarness()
    private let geocoder = FakeGeocodingService()
    private var harness: CoachHarness { flow.coach }
    private var repository: FakeMyCoachRepository { harness.ownCoach }

    /// The editor of a caller who is a coach already, stored at a venue.
    private func makeCoachEditor() async -> CoachProfileEditor {
        repository.stored = Coach.fixture(id: TestFixtures.user.id, weeklyHours: [.fixture()])
        let store = harness.makeMyCoachStore()
        await store.reload()
        return harness.makeEditor(store: store, geocoder: geocoder)
    }

    /// The flow: a town tapped for the area, then a venue typed. Next is held with the line that says what is
    /// missing, until the venue's spot is set on the map.
    @Test func thePlacePageHoldsNextWhileATypedVenueHasNoSpotOfItsOwn() {
        let model = flow.makeFilledModel()
        model.editor.draft.venueName = ""
        model.editor.draft.area = CoachAreaDraft()
        model.editor.draft.pickArea(Self.town)
        #expect(model.allowsNext(from: .place) && model.canSubmit, "the area alone is a whole place")

        model.editor.draft.venueName = "Tennis Club Tiergarten"
        #expect(!model.allowsNext(from: .place) && !model.canSubmit)
        #expect(model.blockingMessage(on: .place) == AppBranding.Coaches.Place.venueSpotNotSet)
        #expect(model.editor.draft.areaIssues.isEmpty, "the area's own line has nothing to say")

        model.editor.draft.area.pickSpot(Self.spot)
        #expect(model.allowsNext(from: .place) && model.canSubmit && model.blockingMessage(on: .place) == nil)
    }

    /// The coach profile page: a coach stored at a venue taps a town for the area. The venue stays named, Save
    /// is held and nothing is sent, until the venue's spot is set or the venue is cleared.
    @Test func theProfilePagesSaveIsHeldWhileTheVenueHasNoSpotOfItsOwn() async {
        let editor = await makeCoachEditor()

        editor.draft.pickArea(Self.town)
        #expect(editor.hasChanges && !editor.canSave && editor.issues == [.venueSpotNotSet])
        let held = await editor.save()
        #expect(held == .notStored && repository.savedDrafts.isEmpty && harness.errorCenter.current == nil)

        editor.draft.area.pickSpot(Self.spot)
        #expect(editor.canSave && editor.issues.isEmpty)
        let saved = await editor.save()
        #expect(saved.coach?.coordinate == Self.spot && saved.coach?.venueName == "Tennis Club Tiergarten")

        editor.draft.pickArea(Self.town)
        editor.draft.venueName = ""
        #expect(editor.canSave, "without a venue a town is a whole place")
    }

    /// The coach profile page, a coach stored without a venue: the stored spot is an area's, kept coarse, so a
    /// venue typed over it is held as the flow holds it, under the line that asks for its spot, until one is
    /// set on the map. A coach stored at a venue renames it over the stored spot, which is the venue's own.
    @Test func aVenueTypedByACoachStoredWithoutOneIsHeldAndAStoredVenueIsRenamedFreely() async {
        repository.stored = Coach.fixture(id: TestFixtures.user.id, venueName: nil, weeklyHours: [.fixture()])
        let store = harness.makeMyCoachStore()
        await store.reload()
        let free = harness.makeEditor(store: store, geocoder: geocoder)
        #expect(!free.hasChanges && free.issues.isEmpty && !free.draft.area.pinsVenue)

        free.draft.venueName = "Tennis Club Tiergarten"
        #expect(free.hasChanges && !free.canSave && free.issues == [.venueSpotNotSet])
        let line = free.draft.venueSpotIssues.first.map(AppBranding.Coaches.Become.message(for:))
        #expect(line == AppBranding.Coaches.Place.venueSpotNotSet, "the page says what it waits for")
        let held = await free.save()
        #expect(held == .notStored && repository.savedDrafts.isEmpty && harness.errorCenter.current == nil)

        free.draft.area.pickSpot(Self.spot)
        #expect(free.canSave && free.issues.isEmpty && free.draft.venueSpotIssues.isEmpty)

        let atAVenue = await makeCoachEditor()
        atAVenue.draft.venueName = "Tennis Club Mitte"
        #expect(atAVenue.canSave && atAVenue.issues.isEmpty, "the stored spot is a venue's: a rename is the coach's to make")
    }

    /// A save without a venue brings the spot back coarser. The row keeps the name it had while the new spot's
    /// is asked for, so nothing changes under the coach; a geocoder that cannot be asked about a spot leaves the
    /// row without a name rather than under the last spot's.
    @Test func theAreasRowKeepsItsNameOverASaveThatBringsTheSpotBackCoarser() async {
        geocoder.localityResult = "Gdańsk"
        let editor = harness.makeEditor(store: flow.store, geocoder: geocoder)
        var draft = CoachDraft.fixture(coordinate: Self.spot)
        draft.venueName = ""
        editor.draft = draft
        await editor.nameArea()
        #expect(editor.areaName == "Gdańsk" && geocoder.localityCoordinates == [Self.spot])

        let saved = await editor.save()
        let coarse = Coordinate(latitude: 54.35, longitude: 18.65)
        #expect(saved.coach?.coordinate == coarse && editor.areaToName == coarse)
        #expect(editor.areaName == "Gdańsk", "the name stays while the coarser spot's is awaited")
        await editor.nameArea()
        #expect(editor.areaName == "Gdańsk" && geocoder.localityCoordinates == [Self.spot, coarse])

        editor.draft.area.pickSpot(AppConfig.Location.mockCenter)
        geocoder.localityError = AppError.network
        await editor.nameArea()
        #expect(editor.areaName == nil, "the last spot's name is not said of one that could not be asked about")
        #expect(harness.logger.count(in: .location, at: .warning, mentioning: "area could not be named") == 1)
    }
}
