import Foundation

/// One place the geocoder offers for a typed query: what to call it, where it is, and a line placing it ("Warsaw,
/// Poland"). Picking one fills the draft's name and spot at once.
nonisolated struct PlaceSuggestion: Identifiable, Equatable, Sendable {
    let title: String
    let subtitle: String?
    let coordinate: Coordinate
    /// The place is one people go to by its name (a club, a hall, a park), not an address or a town: a form that
    /// keeps a venue's name apart from the spot may take the title for it.
    var isVenue = false

    /// The coordinate is part of it: two branches of one chain can share a name and a short address, and the form's
    /// rows need distinct ids.
    var id: String { "\(title)|\(subtitle ?? "")|\(coordinate.latitude),\(coordinate.longitude)" }
}

nonisolated extension [PlaceSuggestion] {
    /// The same places nearest the spot first (the sort is stable, so ties keep the geocoder's order); without a
    /// spot the order given stands.
    func nearestFirst(to bias: Coordinate?) -> [PlaceSuggestion] {
        guard let bias else { return self }
        return sorted { $0.coordinate.distance(to: bias) < $1.coordinate.distance(to: bias) }
    }
}
