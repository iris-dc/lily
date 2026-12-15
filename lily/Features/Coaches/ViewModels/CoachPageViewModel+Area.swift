import Foundation

/// Roughly where a coach without a venue works, on their page: the "Where" section says "Around Gdańsk" over the
/// line that the place is to be agreed, once the reader's device has named the coach's spot
/// (`CoachPageArea`). Until then, and when no name comes, the section reads as it does without one.
extension CoachPageViewModel {
    /// The spot whose surroundings the page asks the name of, which the page's task runs on: the coach's while
    /// they name no venue; `nil` for a coach with one and until a coach is on screen.
    var areaSpot: Coordinate? { coach?.areaSpot }

    /// "Around Gdańsk"; `nil` for a coach with a venue and until the area has a name.
    var areaLine: String? {
        guard let coach, let name = area.name(for: coach) else { return nil }
        return AppBranding.Coaches.Place.around(name)
    }

    /// Asks what the coach's area is called; one request per page and spot at most, and none for a coach with
    /// a venue or an area whose name is kept already.
    func nameArea() async {
        guard let coach else { return }
        await area.load(for: coach)
    }
}
