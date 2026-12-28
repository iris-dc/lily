# Location Models

Source: `lily/Core/Location/Models/`

## Overview

Framework-free position types, so models and tests never import CoreLocation: `Coordinate` with great-circle distance and
the backend's rounding, `LocationFix` as one update reduced to what the service acts on, `PlaceSuggestion` as one place
the geocoder offers for a typed query, the CoreLocation bridge kept in its own file, the mock-fixture offset, and
road-style distance text.

## Interface

- `Coordinate` (`lily/Core/Location/Models/Coordinate.swift:Coordinate`): `nonisolated struct: Codable, Hashable, Sendable`;
  `latitude`, `longitude: Double`; `distance(to:) -> Double` (metres, haversine over an Earth radius of 6,371,000 m);
  `rounded(toDecimals:) -> Coordinate`; `coarse: Coordinate` (rounded to `AppConfig.Events.positionPrecision`).
- `Coordinate` CoreLocation bridge (`lily/Core/Location/Models/Coordinate+CoreLocation.swift`):
  `init(_ coordinate: CLLocationCoordinate2D)`, `clCoordinate: CLLocationCoordinate2D`.
- `Coordinate.aroundMockCenter(lat:lon:) -> Coordinate` (`lily/Core/Location/Models/Coordinate+MockOffset.swift`):
  `AppConfig.Location.mockCenter` plus each fraction times `AppConfig.Location.fixtureSpreadDegrees`.
- `LocationFix` (`lily/Core/Location/Models/LocationFix.swift:LocationFix`): `nonisolated struct: Equatable, Sendable`;
  `coordinate: Coordinate?` (`nil` for updates that only carry status), `isDenied: Bool`.
- `PlaceSuggestion` (`lily/Core/Location/Models/PlaceSuggestion.swift:PlaceSuggestion`): `nonisolated struct:
  Identifiable, Equatable, Sendable`; `title`, `subtitle: String?`, `coordinate`; `id: String`;
  `[PlaceSuggestion].nearestFirst(to: Coordinate?)` (same file, 2026-11-12): the same places nearest the spot first.
- `PlaceMatchPolicy` (`lily/Core/Location/Models/PlaceMatchPolicy.swift:PlaceMatchPolicy` (removed 2026-12-26 with the
  forward lookup it judged; see the entry of that date below)): `nonisolated enum`;
  `static func isUsable(isPointOfInterest: Bool, distanceMeters: Double?) -> Bool`, which geocoded match may stand for
  a typed place (2026-11-06).
- `Measurement<UnitLength>.roadText(locale: Locale = AppLocale.locale) -> String`
  (`lily/Core/Location/Models/Measurement+Road.swift`): `.measurement(width: .abbreviated, usage: .road)`.

## Invariants

- `rounded(toDecimals:)` rounds both components halves away from zero (`Double.rounded()`), as the backend rounds them;
  `coarse` is what Explore sends with a request and what its staleness check compares, so the two cannot drift apart
  (`Coordinate.swift:rounded(toDecimals:)`, `coarse`).
- `distance(to:)` clamps the haversine term with `min(1, sqrt(a))` before `asin` (`Coordinate.swift:distance(to:)`).
- `PlaceSuggestion.id` is title, subtitle and the coordinate, so two namesakes with the same short address (two
  branches of one chain) still get distinct ids, which the form's suggestion `ForEach` keys its rows by
  (`PlaceSuggestion.swift:id`).
- `nearestFirst(to:)` sorts by haversine `distance(to:)` with Swift's stable sort, so ties keep the geocoder's order,
  and a `nil` bias keeps the order given (`PlaceSuggestion.swift:nearestFirst`,
  `PlaceSuggestionTests.nearestFirstOrdersByDistanceToTheBias`).
- `PlaceMatchPolicy.isUsable` keeps a city or an address wherever it lies and a point of interest only within half of
  `AppConfig.Events.placeSearchRegionMeters` of the bias (any when there is no bias): MapKit's region is a hint, so a
  generic venue name could otherwise move a game to another country unseen; `CoreLocationGeocoder.coordinate(for:near:)`
  takes the first usable match (`PlaceMatchPolicy.swift:isUsable` (removed 2026-12-26 with the forward lookup; a place
  is picked from suggestions, each saying `isVenue`), `PlaceMatchPolicyTests`).
- `roadText` reads its default locale per call, so it follows a language or Region change (`Measurement+Road.swift:roadText`).

## Side Effects

- None; `roadText` reads `AppLocale.locale` (`lily/Core/Localization/AppLocale.swift`).

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the suites live under `lilyTests/Location`).

### Corrections of 2026-12-13

- Interface: `Coordinate` gained `distance(from origin: Coordinate?) -> Measurement<UnitLength>?` (metres, `nil`
  while the user's position is unknown) and `isWithinGrain(ofDecimals decimals: Int, from other: Coordinate) -> Bool`
  `[lily/Core/Location/Models/Coordinate.swift:Coordinate.distance(from:)]`,
  `[lily/Core/Location/Models/Coordinate.swift:Coordinate.isWithinGrain]`. `PlaceSuggestion` gained
  `var isVenue = false` `[lily/Core/Location/Models/PlaceSuggestion.swift:PlaceSuggestion.isVenue]`: the place is
  one people go to by its name (a club, a hall, a park), not an address or a town.
- Invariants: `distance(from:)` is the one distance rule every card shares, whatever stands at the spot: it wraps
  `distance(to:)` and answers nothing without an origin; `Coach.distance(from:)` reads it directly since this date
  (`Coordinate.swift:distance(from:)`, `CoordinateTests.theDistanceFromAnOriginIsInMetersAndNothingWithoutOne`,
  which also pins that `EventLocation.distance(from:)` answers the same). `isWithinGrain` is true when both
  components lie less than one step of `decimals` places (`pow(10, -decimals)`) from the other's (superseded
  2026-12-18, the fixes before the merge: within half a step, plus a slack for the arithmetic; the section of that
  date): how a spot kept
  rounded is recognised as the one it was rounded from, whichever way a half went, since this device and the
  backend part ways on a next decimal of exactly five (`Coordinate.swift:isWithinGrain`,
  `CoordinateTests.aRoundedSpotLiesWithinTheGrainOfTheOneItCameFrom`; its one caller is
  `CoachDraft.isStored(_:as:)`). `isVenue` is not part of `PlaceSuggestion.id`, and a suggestion says nothing of
  the kind unless its maker sets it (`PlaceSuggestion.swift:id`, `isVenue`); a form that keeps a venue's name apart
  from the spot (`CoachDraft.pickArea`) may take the title of a venue for it.
- Side Effects: none.
- Verification: `./scripts/ci.sh unit`; `lilyTests/Location/CoordinateTests.swift` (the two tests named above) and
  `lilyTests/Location/PlaceSuggestionTests.swift` (`theMockTellsAVenueFromATown`).

### The fixes before the merge (2026-12-18)

- Interface: `isWithinGrain(ofDecimals decimals: Int, from other: Coordinate) -> Bool` keeps its signature;
  `Coordinate` gained the private constant `grainSlack` (`1e-6`, a fraction of the step)
  `[lily/Core/Location/Models/Coordinate.swift:Coordinate.isWithinGrain]`,
  `[lily/Core/Location/Models/Coordinate.swift:Coordinate.grainSlack]`.
- Invariants: `isWithinGrain` is true when both components lie within half a step of `decimals` places from the
  other's: `abs(difference) <= pow(10, -decimals) * (0.5 + grainSlack)`. Rounding moves a component by half a step at
  most, so a spot kept rounded is still recognised as the one it was rounded from, whichever way a half went (this
  device and the backend part ways on a next decimal of exactly five), and the neighbouring cell is another spot. The
  slack is for the arithmetic alone: far above what binary arithmetic adds to a half, far below anything a map can
  show. What was wrong: the check accepted anything less than a whole step away, so an area moved into the cell beside
  the stored one passed for the stored one, and a save whose answer was lost could pass for one that landed
  (`Coordinate.swift:isWithinGrain`; its one caller is still
  `lily/Features/Coaches/Models/CoachDraft+Spot.swift:CoachDraft.isStored`).
- Side Effects: none.
- Verification: `./scripts/ci.sh unit`; `lilyTests/Location/CoordinateTests.swift`,
  `aRoundedSpotLiesWithinTheGrainOfTheOneItCameFrom` (re-pinned: both ways a half can go are within the grain, the
  cells beside them are not) and `aHalfLiesWithinTheGrainOfBothItsNeighbours` (four halves, on both sides of zero and
  at 0, 2 and 4 places: half a step either way is within, six tenths of a step is not); through its caller,
  `lilyTests/Coaches/CoachStoredSpotTests.swift`, `theCellBesideIsAnotherArea`. The gate:
  the merge gate of 2026-12-18.

### Corrections of 2026-12-26 (part 11, track t2)

- Interface: `PlaceMatchPolicy` is removed with the forward lookup it judged
  (`lily/Core/Location/Models/PlaceMatchPolicy.swift` and `lilyTests/Location/PlaceMatchPolicyTests.swift` are
  deleted); the two entries above that describe it are history.
- Invariants, Side Effects: none changed otherwise.
- Verification: `./scripts/ci.sh unit` (not run in this step).
