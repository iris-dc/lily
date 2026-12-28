# Location

Source: `lily/Core/Location/`

## Overview

One-shot access to the user's position and the geocoding behind the event form's place, split into the protocols
screens depend on (`Interfaces/`), framework-free coordinate types (`Models/`), and the CoreLocation/MapKit, cached and
mock services (`Implementations/`). No source files live
directly in this directory.

## Subdirectories & Boundaries

- Interfaces: [./Interfaces/EGM.md](./Interfaces/EGM.md) - `LocationService` (one `currentLocation() async -> Coordinate?`
  that never throws, plus `forgetMissingFix()`), `LocationUpdateSource` (the stream seam over CoreLocation) and
  `GeocodingService` (`placeName(for coordinate:)` and `suggestions(for:near:)`, biased to a spot; "nothing
  answers" is `nil` or empty; since 2026-12-13 also `localityName(for:)`, the town a spot lies in, the one
  requirement that throws: `AppError.network` when the geocoder could not be asked. The forward lookup
  `coordinate(for:near:)` is removed since 2026-12-26: nothing called it).
- Models: [./Models/EGM.md](./Models/EGM.md) - `Coordinate` (haversine distance, the backend's `coarse` rounding;
  since 2026-12-13 `distance(from:)`, the cards' one distance rule, and `isWithinGrain(ofDecimals:from:)`, which since
  2026-12-18, the fixes before the merge, holds a spot to half a step of its rounding, so the cell beside it is
  another spot),
  `LocationFix`, `PlaceSuggestion` (since 2026-12-13 with `isVenue`), the CoreLocation bridge, the mock-fixture
  offset and road-style distance text.
- Implementations: [./Implementations/EGM.md](./Implementations/EGM.md) - `CoreLocationService` (first fix or timeout in
  one structured race), `CachedLocationService` (one shared upstream request, a TTL per outcome),
  `CoreLocationUpdateSource` (`CLLocationUpdate.liveUpdates()`), `MockLocationService`, `CoreLocationGeocoder`
  (MapKit's `MKGeocodingRequest`/`MKReverseGeocodingRequest`, type-ahead through `MKLocalSearchCompleter`; the
  `CLGeocoder` routes are deprecated on iOS 26; logs
  outcomes only, never the text) and `MockGeocodingService` (a non-blank name lands deterministically in the fixtures'
  neighbourhood through `Coordinate.aroundMockCenter`, every spot is called "Berlin", as a place and, since
  2026-12-13, as a locality; a typed name that matches no demo city is offered as a venue).
