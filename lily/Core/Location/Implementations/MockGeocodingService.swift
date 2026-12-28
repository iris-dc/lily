import Foundation

#if DEBUG
/// Deterministic geocoding for previews, tests and `-mock-location` runs: every suggested name lands somewhere fixed
/// in the fixtures' neighbourhood (the same name always on the same spot), and every spot is called after the demo
/// city. The bias is ignored: the spots are fixed already, and the mock never fails.
final class MockGeocodingService: GeocodingService {
    func placeName(for coordinate: Coordinate) async -> String? {
        Self.demoCity
    }

    /// Every spot of the mock world lies in the demo city.
    func localityName(for coordinate: Coordinate) async -> String? {
        Self.demoCity
    }

    private static let demoCity = "Berlin"

    /// The demo cities whose names start with the query, else the query itself as a place of its own, a venue, so
    /// any typed name can be picked and always lands on its deterministic spot.
    func suggestions(for query: String, near bias: Coordinate?) async -> [PlaceSuggestion] {
        guard let trimmed = query.nonBlankTrimmed else { return [] }
        let cities = ["Warsaw", "Gdansk", "Berlin", "Hamburg", "Munich", "Prague", "Paris", "Madrid"]
        let matches = cities.filter { $0.lowercased().hasPrefix(trimmed.lowercased()) }
        let titles = matches.isEmpty ? [trimmed] : matches
        return titles.prefix(AppConfig.Events.placeSuggestionCount).map { title in
            PlaceSuggestion(title: title, subtitle: nil, coordinate: Self.spot(named: title), isVenue: matches.isEmpty)
        }
    }

    /// The fixed spot of a name: the same name always lands on the same place of the fixtures' neighbourhood.
    static func spot(named name: String) -> Coordinate {
        let seed = name.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return .aroundMockCenter(lat: Double(seed % 7) / 7 - 0.5, lon: Double(seed % 11) / 11 - 0.5)
    }
}
#endif
