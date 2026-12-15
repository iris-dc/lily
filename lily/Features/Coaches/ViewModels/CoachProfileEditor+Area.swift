import Foundation

/// The name of the coach's area, for the coach's own eyes: the wire carries the spot alone, so what its
/// surroundings are called is asked of the device's geocoder at an area's grain (the town, never an address),
/// once per spot the coach chose, and shown on the area's row and in its search field. The field is a search
/// and holds no content of its own: once the area is chosen it reads what the area is called (the tapped
/// place's own name, else the geocoder's), so it never stands empty over an area that is set; what is typed
/// there looks for another, and with the search over the field reads the area again.
extension CoachProfileEditor {
    /// The spot there is a name to ask for, which the row's task runs on: the one the coach chose; `nil` while
    /// the draft's spot is only proposed.
    var areaToName: Coordinate? { draft.area.isChosen ? draft.coordinate : nil }

    /// What the area's row calls the area: the last name the geocoder gave a spot the coach chose. It stays
    /// while the next spot's name is awaited, so a save that only brought the spot back coarser changes nothing
    /// on the row; `nil` while the spot is only proposed, was not asked about yet, or has no name.
    var areaName: String? { areaToName == nil ? nil : namedArea?.name }

    /// What the search field asks the geocoder about: the words typed there, never the area's own name, which
    /// the field holds while nothing is searched for.
    var areaSearchQuery: String? {
        guard let query = draft.area.placeSuggestionQuery, query != areaName else { return nil }
        return query
    }

    /// Asks what the surroundings of the chosen spot are called, unless that is known already, and shows the
    /// answer in the search field. An answer for a spot the draft has left meanwhile is dropped; a geocoder that
    /// could not be asked leaves the row and the field without a name rather than under the last spot's.
    func nameArea() async {
        guard let spot = areaToName, namedArea?.coordinate != spot else { return }
        let held = draft.area.locationName
        var name: String?
        do {
            name = try await geocoder.localityName(for: spot)?.nonBlankTrimmed
            logger.debug(.location, name == nil ? "The coach's area has no name on this device" : "The coach's area was named")
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.warning(.location, "The coach's area could not be named: \(error)")
        }
        guard !Task.isCancelled, areaToName == spot else { return }
        let last = namedArea?.name
        namedArea = name.map { NamedArea(coordinate: spot, name: $0) }
        showAreaName(over: held, or: last)
    }

    /// The search field was left: with the area chosen it reads what the area is called again, whatever was
    /// typed or cleared there. Words that still look for another spot (a tapped place's name edited, so the
    /// area no longer counts as chosen) stay: the page is asking for a choice.
    func settleAreaSearch() {
        guard draft.area.isChosen, let resting = draft.area.suggestedName ?? areaName,
              draft.area.locationName != resting else { return }
        fill { $0.area.locationName = resting }
    }

    /// The field takes the name the chosen spot was just given, in the place of what it held when the spot was
    /// chosen (nothing, the last area's name, the words that found a place the map then moved away from), or
    /// of the `last` area's name, which a save that answered before the geocoder put there. A tapped place's
    /// own name stays, and so does anything typed while the name was awaited.
    private func showAreaName(over held: String, or last: String?) {
        let (name, shown) = (areaName ?? "", draft.area.locationName)
        guard draft.area.suggestedName == nil, shown == held || shown == last, name != shown else { return }
        fill { $0.area.locationName = name }
    }
}
