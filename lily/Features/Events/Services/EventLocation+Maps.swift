import CoreLocation
import MapKit

extension EventLocation {
    /// Hands the place to Apple Maps under its own name, for directions and a look around.
    func openInMaps() {
        let item = MKMapItem(location: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude),
                             address: nil)
        item.name = name
        item.openInMaps()
    }
}
