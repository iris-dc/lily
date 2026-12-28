import Foundation

/// The games and tournaments standing on one spot of the map, drawn as one pin: two at the same venue (often one
/// typed name geocoded twice) overlapped pixel for pixel, and the one behind could never be selected. Selecting the
/// stack pulls up the map's panel, a page to each member.
nonisolated struct EventMapStack: Identifiable, Equatable, Sendable {
    /// The anchor's spot rounded to `AppConfig.Events.mapStackDecimals`, so the same spot keeps the same identity
    /// across reloads; a second stack whose anchor rounds the same way takes the anchor's id after it. The anchor
    /// is the member first by id among those that opened the stack, whatever order the feed lists them in.
    let id: String
    /// Where the pin stands: the anchor's spot.
    let coordinate: Coordinate
    let entries: [MapEntry]

    /// The member the panel shows: the one kept by its id while it stands on the spot, else the first (none
    /// chosen yet, or the chosen one has left).
    func index(ofShown id: MapEntry.ID?) -> Int {
        entries.firstIndex { $0.id == id } ?? 0
    }

    /// What the pin is labelled with: its one member's title, or the shared place once there are several.
    var title: String { entries.count == 1 ? entries[0].title : entries[0].location.name }

    /// Entries within `AppConfig.Events.mapStackRadiusMeters` of a stack's anchor share its pin. A distance, not a
    /// rounded grid, so two spots centimetres apart on either side of a rounding boundary still share one pin.
    /// Which spots share a pin, where the pin stands and what it is called by are settled in the order of the
    /// entries' ids, never the feed's: a reload or a filter that puts another member first must leave the pin,
    /// and a panel open on it, where they are. The feed's order is kept between stacks and within one.
    static func stacks(of entries: [MapEntry]) -> [EventMapStack] {
        var anchors: [(spot: Coordinate, id: String)] = []
        var stackOf: [MapEntry.ID: Int] = [:]
        for entry in entries.sorted(by: { $0.id < $1.id }) {
            let spot = entry.location.coordinate
            if let index = anchors.firstIndex(where: { $0.spot.distance(to: spot) <= AppConfig.Events.mapStackRadiusMeters }) {
                stackOf[entry.id] = index
            } else {
                stackOf[entry.id] = anchors.count
                anchors.append((spot, identity(of: entry, among: anchors.map(\.id))))
            }
        }
        var order: [Int] = []
        var members: [Int: [MapEntry]] = [:]
        for entry in entries {
            guard let index = stackOf[entry.id] else { continue }
            if members[index] == nil { order.append(index) }
            members[index, default: []].append(entry)
        }
        return order.map { EventMapStack(id: anchors[$0].id, coordinate: anchors[$0].spot, entries: members[$0] ?? []) }
    }

    /// A new stack's id: its anchor's rounded spot, with the anchor's own id after it when an earlier stack's
    /// anchor rounds the same way.
    private static func identity(of anchor: MapEntry, among taken: [String]) -> String {
        let id = key(for: anchor.location.coordinate)
        return taken.contains(id) ? "\(id):\(anchor.id)" : id
    }

    private static func key(for coordinate: Coordinate) -> String {
        String(format: "%.\(AppConfig.Events.mapStackDecimals)f:%.\(AppConfig.Events.mapStackDecimals)f",
               coordinate.latitude,
               coordinate.longitude)
    }
}
