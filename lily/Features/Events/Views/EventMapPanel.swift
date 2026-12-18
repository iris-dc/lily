import SwiftUI

/// The panel for the selected spot of the Explore map: one game or tournament to a page, and with several on the
/// spot the pages side by side, the next one's edge showing, so a sideways drag, the steps in each page's heading
/// or a tap on that edge goes from one to the other (`MapPanelPagesRow`). Each page is a view of its own, so one's
/// join never shows on its neighbour; only the shown page takes touches and speaks to VoiceOver.
struct EventMapPanel: View {
    let stack: EventMapStack
    let events: EventListViewModel
    let host: EventsMapHost
    let onDismiss: () -> Void
    /// The entry on the shown page, by its id from the panel's first frame: a reload may reorder the spot or put
    /// another entry first, and the page must not change hands.
    @State private var selection: MapPanelSelection
    @State private var isExpanded = false
    @State private var axisLock = DragAxisLock()

    init(stack: EventMapStack, events: EventListViewModel, host: EventsMapHost, onDismiss: @escaping () -> Void) {
        self.stack = stack
        self.events = events
        self.host = host
        self.onDismiss = onDismiss
        _selection = State(initialValue: MapPanelSelection(openingOn: stack))
    }

    private var count: Int { stack.entries.count }

    var body: some View {
        let shown = selection.index(in: stack)
        let window = MapPanelPaging.window(around: shown, count: count)
        MapPanelPagesRow(count: count, shown: shown, first: window.lowerBound, axisLock: axisLock, onShow: show) {
            ForEach(Array(stack.entries[window].enumerated()), id: \.element.id) { offset, entry in
                let index = window.lowerBound + offset
                page(for: entry, chrome: chrome(at: index))
                    .allowsHitTesting(index == shown)
                    .accessibilityHidden(index != shown)
                    .transition(.identity)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.mapSelectedCard)
    }

    @ViewBuilder
    private func page(for entry: MapEntry, chrome: MapPanelChrome) -> some View {
        switch entry {
        case .event(let event):
            EventMapPanelPage(event: event, listing: events, isExpanded: $isExpanded, chrome: chrome)
        case .tournament(let tournament):
            if let tournaments = host.tournaments {
                TournamentMapPanelPage(tournament: tournament, listing: tournaments, isExpanded: $isExpanded, chrome: chrome)
            }
        }
    }

    private func chrome(at index: Int) -> MapPanelChrome {
        guard count > 1 else { return MapPanelChrome(host: host, onDismiss: onDismiss, pager: nil, axisLock: nil) }
        let pager = MapPanelPager(place: stack.entries[0].location.name, position: index + 1, count: count) { step in
            show(index + step)
        }
        return MapPanelChrome(host: host, onDismiss: onDismiss, pager: pager, axisLock: axisLock)
    }

    private func show(_ index: Int) {
        selection.show(index, in: stack)
    }
}
