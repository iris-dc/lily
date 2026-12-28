import Foundation

/// Offers places for what is being typed and turns a pinned spot into a name, so a form's place is a tapped
/// suggestion or a spot set on the map. A `bias` favours places around it (the draft's spot or the user's position)
/// without excluding the rest, so a venue name is offered nearby while a city name still finds the city.
protocol GeocodingService {
    /// What the place around the spot is called, or `nil` when nothing is known there.
    func placeName(for coordinate: Coordinate) async -> String?
    /// What the spot's surroundings are called at an area's grain, the town or city it lies in ("Gdańsk"), where
    /// `placeName` answers an address; `nil` when the spot lies in none. Throws `AppError.network` when the
    /// geocoder could not be asked (offline, throttled, a server failure), so a spot that was never looked up is
    /// never called nameless; a cancelled caller gets `CancellationError`.
    func localityName(for coordinate: Coordinate) async throws -> String?
    /// Places answering to a partial query, nearest the bias first, distinct by id, at most
    /// `AppConfig.Events.placeSuggestionCount`; empty when nothing does or the geocoder could not be asked.
    func suggestions(for query: String, near bias: Coordinate?) async -> [PlaceSuggestion]
}
