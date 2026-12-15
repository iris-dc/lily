import Foundation
import MapKit
import Testing
@testable import lily

/// What the geocoder asks MapKit, as far as it can be read without a network: the reverse geocode behind an
/// area's name is asked in the language it is handed, which the geocoder takes from the app's own choice.
@MainActor
struct CoreLocationGeocoderRequestTests {
    @Test func aSpotsNameIsAskedInTheLanguageItIsHanded() throws {
        let spot = Coordinate(latitude: 54.352, longitude: 18.6466)
        let polish = Locale(identifier: "pl_PL")

        let request = try #require(CoreLocationGeocoder.reverseRequest(for: spot, in: polish))

        #expect(request.preferredLocale == polish, "MapKit left to itself answers in the system's language")
        #expect(Coordinate(request.location.coordinate) == spot)
    }
}
