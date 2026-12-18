import Foundation

/// Which member of a spot the map's panel shows, kept by its id from the moment the panel opens: a reload or a
/// filter may reorder the spot or put another member first, and the page must not change hands under the
/// person reading it. A member that left the spot gives way to the first.
nonisolated struct MapPanelSelection: Equatable, Sendable {
    private(set) var shownID: MapEntry.ID?

    /// A panel opens on the spot's first member, as the spot holds it then.
    init(openingOn stack: EventMapStack) {
        shownID = stack.entries.first?.id
    }

    /// Where the shown member stands in the spot as it is now.
    func index(in stack: EventMapStack) -> Int {
        stack.index(ofShown: shownID)
    }

    /// A step or a drag goes to the member at `index`, held to the spot's ends.
    mutating func show(_ index: Int, in stack: EventMapStack) {
        guard !stack.entries.isEmpty else { return }
        shownID = stack.entries[min(max(index, 0), stack.entries.count - 1)].id
    }
}
