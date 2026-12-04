import Foundation

/// What a page of the map's panel takes from the panel and the map around it.
struct MapPanelChrome {
    let host: EventsMapHost
    let onDismiss: () -> Void
    /// The steps between the things standing on the spot; `nil` for a spot with one.
    let pager: MapPanelPager?
}
