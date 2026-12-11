import Foundation

/// The games and tournaments standing on one spot of the map, drawn as one pin: two at the same venue (often one
/// typed name geocoded twice) overlapped pixel for pixel, and the one behind could never be selected. Selecting the
/// stack pulls up the map's panel, a page to each member.
nonisolated struct EventMapStack: Identifiable, Equatable, Sendable {
    /// The first spot rounded to `AppConfig.Events.mapStackDecimals`, so the same spot keeps the same identity across
    /// reloads; a second stack whose first spot rounds the same way takes its first entry's id after it.
    let id: String
    let coordinate: Coordinate
    let entries: [MapEntry]

    /// The member the panel shows: the one kept by its id while it stands on the spot, else the first (none
    /// chosen yet, or the chosen one has left).
    func index(ofShown id: MapEntry.ID?) -> Int {
        entries.firstIndex { $0.id == id } ?? 0
    }

    /// What the pin is labelled with: its one member's title, or the shared place once there are several.
    var title: String { entries.count == 1 ? entries[0].title : entries[0].location.name }

    /// Puts each entry in the first stack whose first spot lies within `AppConfig.Events.mapStackRadiusMeters`, else
    /// opens a new one, keeping the feed's order between stacks and within one. A distance, not a rounded grid, so two
    /// spots centimetres apart on either side of a rounding boundary still share one pin.
    static func stacks(of entries: [MapEntry]) -> [EventMapStack] {
        var anchors: [Coordinate] = []
        var groups: [[MapEntry]] = []
        for entry in entries {
            let spot = entry.location.coordinate
            if let index = anchors.firstIndex(where: { $0.distance(to: spot) <= AppConfig.Events.mapStackRadiusMeters }) {
                groups[index].append(entry)
            } else {
                anchors.append(spot)
                groups.append([entry])
            }
        }
        var usedIDs = Set<String>()
        return groups.map { members in
            var id = key(for: members[0].location.coordinate)
            if usedIDs.contains(id) { id += ":\(members[0].id)" }
            usedIDs.insert(id)
            return EventMapStack(id: id, coordinate: members[0].location.coordinate, entries: members)
        }
    }

    private static func key(for coordinate: Coordinate) -> String {
        String(format: "%.\(AppConfig.Events.mapStackDecimals)f:%.\(AppConfig.Events.mapStackDecimals)f",
               coordinate.latitude,
               coordinate.longitude)
    }
}
