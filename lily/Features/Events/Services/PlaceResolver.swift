import Foundation

/// Names a draft's place before it is sent. A draft goes out only with a place that was chosen (a tapped suggestion
/// or a spot set on the map: `PlacePickingDraft.placeChosen`), so it always has its spot; the one half that can be
/// missing is the name of a spot set on the map. That name comes from the geocoder, asked for at most
/// `AppConfig.Events.placeNameTimeout`, falling back to the coordinates as text, never blank. Logs outcomes only,
/// never the text: a place name is the user's content.
struct PlaceResolver {
    let geocoder: any GeocodingService
    let logger: any Logging
    var sleep: Sleep = systemSleep

    /// The draft with its place named; one that has a name, or no spot to name, comes back as it is.
    func resolve(_ draft: EventDraft) async -> EventDraft {
        guard draft.trimmedLocationName.isEmpty, let coordinate = draft.coordinate else { return draft }
        var resolved = draft
        resolved.locationName = await placeName(for: coordinate, leaving: draft.locationDetailReserve)
        logger.info(.location, "The draft's place was named after its spot")
        return resolved
    }

    /// The geocoder's name when it answers in time and fits what the draft's detail line leaves of the backend's
    /// cap, else the coordinates as the map row shows them: always non-blank, and never past the cap once the
    /// detail is appended (the draft keeps the detail within `locationNameSpotReserve` of the cap).
    private func placeName(for coordinate: Coordinate, leaving reserve: Int) async -> String {
        let limit = AppConfig.Events.Creation.locationNameMaxLength - reserve
        let answer = Answer()
        do {
            try await Deadline.within(AppConfig.Events.placeNameTimeout, sleep: sleep) { [geocoder] in
                answer.name = await geocoder.placeName(for: coordinate)
            }
        } catch {
            // The cancelled lookup may still answer a moment later: what came after the deadline is not read.
            logger.warning(.location, "Naming the draft's spot outlasted its deadline; the coordinates stand in")
            return AppBranding.Events.Create.coordinateText(coordinate)
        }
        if let name = answer.name?.nonBlankTrimmed, name.wireLength <= limit {
            return name
        }
        return AppBranding.Events.Create.coordinateText(coordinate)
    }

    /// Where the geocoder's answer lands, for the side of the deadline that reads it.
    private final class Answer {
        var name: String?
    }
}
