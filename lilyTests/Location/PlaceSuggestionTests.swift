import Foundation
import Testing
@testable import lily

/// Place suggestions and the mock geocoder that serves them offline under `-mock-location`.
@MainActor
struct PlaceSuggestionTests {
    private let mock = MockGeocodingService()

    /// Two branches of one chain share a name and a short address; the spot keeps their rows apart.
    @Test func theIdTellsNamesakesApartByTheirSpot() {
        let first = PlaceSuggestion(title: "Decathlon", subtitle: nil, coordinate: .init(latitude: 52.5, longitude: 13.4))
        let second = PlaceSuggestion(title: "Decathlon", subtitle: nil, coordinate: .init(latitude: 52.6, longitude: 13.3))
        #expect(first.id != second.id)
        #expect(first.id == PlaceSuggestion(title: "Decathlon", subtitle: nil, coordinate: first.coordinate).id)
    }

    /// The demo cities a query starts, case-insensitively, each on the spot its name geocodes to.
    @Test func theMockSuggestsTheDemoCitiesTheQueryStarts() async {
        let suggestions = await mock.suggestions(for: " gd ", near: nil)
        let geocoded = await mock.coordinate(for: "Gdansk", near: nil)
        #expect(suggestions.map(\.title) == ["Gdansk"])
        #expect(geocoded != nil && suggestions.first?.coordinate == geocoded)
    }

    /// The geocoder's rows favour what is close: nearest the bias first, the given order without one.
    @Test func nearestFirstOrdersByDistanceToTheBias() {
        let gdansk = Coordinate(latitude: 54.35, longitude: 18.65)
        let near = PlaceSuggestion(title: "Gdansk", subtitle: nil, coordinate: .init(latitude: 54.35, longitude: 18.65))
        let far = PlaceSuggestion(title: "Jeddah", subtitle: nil, coordinate: .init(latitude: 21.49, longitude: 39.18))
        #expect([far, near].nearestFirst(to: gdansk) == [near, far])
        #expect([far, near].nearestFirst(to: nil) == [far, near])
    }

    /// A query no demo city starts is offered as a place of its own; a blank one asks for nothing.
    @Test func theMockOffersTheQueryItselfAndNothingForBlank() async {
        #expect(await mock.suggestions(for: "Dave's backyard", near: nil).map(\.title) == ["Dave's backyard"])
        #expect(await mock.suggestions(for: "  ", near: nil).isEmpty)
        #expect(await mock.suggestions(for: "M", near: nil).count <= AppConfig.Events.placeSuggestionCount)
    }

    /// A demo city is a town, not a venue; a place the query names itself is one, so a form that keeps a venue's
    /// name apart from the spot may take the title for it. A suggestion says nothing of the kind unless told.
    @Test func theMockTellsAVenueFromATown() async {
        let town = await mock.suggestions(for: "Gdansk", near: nil)
        let venue = await mock.suggestions(for: "Mauerpark", near: nil)
        #expect(town.first?.isVenue == false && venue.first?.isVenue == true)
        #expect(!PlaceSuggestion(title: "Anywhere", subtitle: nil, coordinate: AppConfig.Location.mockCenter).isVenue)
    }
}
