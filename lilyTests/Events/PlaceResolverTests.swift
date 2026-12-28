import Foundation
import Testing
@testable import lily

/// The resolver that names a draft's spot before the send, when the host set one on the map and typed no name.
@MainActor
struct PlaceResolverTests {
    private let geocoder = FakeGeocodingService()
    private let logger = SpyLogger()
    private let spot = AppConfig.Location.mockCenter

    private var resolver: PlaceResolver { PlaceResolver(geocoder: geocoder, logger: logger) }

    /// A valid draft whose place is as given, its spot set on the map.
    private func draft(name: String, coordinate: Coordinate?) -> EventDraft {
        var draft = EventDraft.fixture(now: EventDraftTests.now)
        draft.locationName = name
        draft.coordinate = coordinate
        draft.spotPickedOnMap = true
        draft.suggestedName = nil
        return draft
    }

    @Test func aNamedPlacePassesUntouchedAndAsksNothing() async {
        let complete = draft(name: "Park", coordinate: spot)
        let resolved = await resolver.resolve(complete)
        #expect(resolved == complete)
        #expect(geocoder.reversedCoordinates.isEmpty && logger.messages(in: .location).isEmpty)
    }

    /// Nothing is looked up for a name: a draft no form sends (a name, no spot) comes back as it is.
    @Test func aDraftWithoutASpotIsLeftAsItIs() async {
        let spotless = draft(name: "Gdansk", coordinate: nil)
        #expect(await resolver.resolve(spotless) == spotless)
        #expect(geocoder.reversedCoordinates.isEmpty)
    }

    /// The reverse name must survive the backend's cap; one over it falls back like none, so the payload never earns a 400.
    @Test func aMissingNameComesFromTheGeocoderOrFallsBackToTheCoordinates() async {
        geocoder.nameResult = "Mauerpark"
        #expect(await resolver.resolve(draft(name: "  ", coordinate: spot)).trimmedLocationName == "Mauerpark")
        #expect(logger.count(in: .location, at: .info, mentioning: "named after its spot") == 1)

        geocoder.nameResult = nil
        let bare = await resolver.resolve(draft(name: "", coordinate: spot))
        #expect(bare.trimmedLocationName == AppBranding.Events.Create.coordinateText(spot))

        geocoder.nameResult = String(repeating: "x", count: AppConfig.Events.Creation.locationNameMaxLength + 1)
        let capped = await resolver.resolve(draft(name: "", coordinate: spot))
        #expect(capped.trimmedLocationName == AppBranding.Events.Create.coordinateText(spot))
    }

    /// The reverse name is capped to what the detail line leaves of the cap, so the composed name never passes it.
    @Test func theReverseNameLeavesRoomForTheDetailLine() async {
        var spotOnly = draft(name: "", coordinate: spot)
        spotOnly.locationDetail = "apt 4"
        geocoder.nameResult = String(repeating: "x", count: AppConfig.Events.Creation.locationNameMaxLength - 3)

        let resolved = await resolver.resolve(spotOnly)

        #expect(resolved.trimmedLocationName == AppBranding.Events.Create.coordinateText(spot),
                "a name that fits the cap but not the detail's budget falls back to the coordinates")
        #expect(resolved.composedLocationName.wireLength <= AppConfig.Events.Creation.locationNameMaxLength)
    }

    /// The form takes no touches while it submits, so a geocoder that does not answer is waited for only up to
    /// the deadline: the coordinates stand in for the name, and the late answer is dropped.
    @Test func aGeocoderThatDoesNotAnswerIsNotWaitedFor() async {
        geocoder.nameResult = "Mauerpark"
        geocoder.whileNameIsAsked = { try? await Task.sleep(for: .seconds(600)) }
        let impatient = PlaceResolver(geocoder: geocoder, logger: logger, sleep: { _ in })

        let resolved = await impatient.resolve(draft(name: "", coordinate: spot))

        #expect(resolved.trimmedLocationName == AppBranding.Events.Create.coordinateText(spot))
        #expect(logger.count(in: .location, at: .warning, mentioning: "outlasted its deadline") == 1)
    }
}
