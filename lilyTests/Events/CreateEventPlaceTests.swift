import Foundation
import Testing
@testable import lily

/// The create form's place lookups: biased to the draft's spot or the user's position.
@MainActor
struct CreateEventPlaceTests {
    private let gdansk = Coordinate(latitude: 54.352, longitude: 18.6466)

    /// The suggestions pass straight through, favouring the draft's spot, else the position `prepare()` read.
    @Test func suggestionsAreBiasedToTheDraftsSpotElseThePosition() async {
        let harness = CreateEventHarness(locationService: MockLocationService(coordinate: gdansk))
        let warsaw = PlaceSuggestion(title: "Warsaw", subtitle: "Poland", coordinate: .init(latitude: 52.23, longitude: 21.01))
        harness.geocoder.suggestionsResult = [warsaw]
        await harness.viewModel.prepare()

        #expect(await harness.viewModel.placeSuggestions(for: "War") == [warsaw])
        harness.viewModel.draft.pickSpot(AppConfig.Location.mockCenter)
        _ = await harness.viewModel.placeSuggestions(for: "Wars")
        harness.viewModel.draft.coordinate = nil
        _ = await harness.viewModel.placeSuggestions(for: "Warsa")

        #expect(harness.geocoder.suggestionQueries == ["War", "Wars", "Warsa"])
        #expect(harness.geocoder.suggestionBiases == [gdansk, AppConfig.Location.mockCenter, gdansk])
    }
}
