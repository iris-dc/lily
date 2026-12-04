import SwiftUI

/// The panel for the selected spot of the Explore map: one game or tournament at a time, with steps between them
/// when several stand on the spot. Each one's page is a view of its own, so one's join never shows on its neighbour.
struct EventMapPanel: View {
    let stack: EventMapStack
    let events: EventListViewModel
    let host: EventsMapHost
    let onDismiss: () -> Void
    /// The entry on the page, by its id: a reload may reorder the spot, and the page must not change hands.
    @State private var shownID: MapEntry.ID?
    @State private var isExpanded = false

    var body: some View {
        // The first entry until a step is taken, and again when the one shown has left the spot.
        let shown = stack.entries.firstIndex { $0.id == shownID } ?? 0
        page(for: stack.entries[shown], chrome: chrome(at: shown))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.mapSelectedCard)
    }

    @ViewBuilder
    private func page(for entry: MapEntry, chrome: MapPanelChrome) -> some View {
        switch entry {
        case .event(let event):
            EventMapPanelPage(event: event, listing: events, isExpanded: $isExpanded, chrome: chrome)
                .id(entry.id)
        case .tournament(let tournament):
            if let tournaments = host.tournaments {
                TournamentMapPanelPage(tournament: tournament, listing: tournaments, isExpanded: $isExpanded, chrome: chrome)
                    .id(entry.id)
            }
        }
    }

    private func chrome(at shown: Int) -> MapPanelChrome {
        let count = stack.entries.count
        let pager = count > 1
            ? MapPanelPager(place: stack.entries[0].location.name, position: shown + 1, count: count) { step in
                shownID = stack.entries[min(max(shown + step, 0), count - 1)].id
            }
            : nil
        return MapPanelChrome(host: host, onDismiss: onDismiss, pager: pager)
    }
}
