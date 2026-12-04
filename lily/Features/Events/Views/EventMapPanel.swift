import SwiftUI

/// The panel for the selected spot of the events map: one event at a time, with steps between them when several
/// stand on the spot. Each event's page is a view of its own, so one event's join never shows on its neighbour.
struct EventMapPanel: View {
    let stack: EventMapStack
    let listing: EventListViewModel
    let host: EventsMapHost
    let onDismiss: () -> Void
    /// The event on the page, by its id: a reload may reorder the spot's events, and the page must not change hands.
    @State private var shownID: SportEvent.ID?
    @State private var isExpanded = false

    var body: some View {
        // The first event until a step is taken, and again when the one shown has left the spot.
        let shown = stack.events.firstIndex { $0.id == shownID } ?? 0
        let event = stack.events[shown]
        EventMapPanelPage(event: event, listing: listing, isExpanded: $isExpanded, chrome: chrome(at: shown))
            .id(event.id)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.mapSelectedCard)
    }

    private func chrome(at shown: Int) -> EventMapPanelPage.Chrome {
        let count = stack.events.count
        let pager = count > 1
            ? MapPanelPager(place: stack.events[0].locationName, position: shown + 1, count: count) { step in
                shownID = stack.events[min(max(shown + step, 0), count - 1)].id
            }
            : nil
        return EventMapPanelPage.Chrome(host: host, onDismiss: onDismiss, pager: pager)
    }
}
