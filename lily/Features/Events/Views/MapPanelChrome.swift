import Foundation

/// What a page of the map's panel takes from the panel and the map around it.
struct MapPanelChrome {
    let host: EventsMapHost
    let onDismiss: () -> Void
    /// The steps between the things standing on the spot; `nil` for a spot with one.
    let pager: MapPanelPager?
    /// Which way a drag set off, shared with the row that pages the spot's things; `nil` for a spot with one,
    /// whose panel reads every drag.
    let axisLock: DragAxisLock?
}
