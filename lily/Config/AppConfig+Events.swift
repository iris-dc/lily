import Foundation

nonisolated extension AppConfig.Events {
    /// The distance slider's reach, in kilometres, and the notch it moves by.
    static let filterRadiusRangeKilometers: ClosedRange<Double> = 5...150
    static let filterRadiusStepKilometers: Double = 5
    static let metersPerKilometer: Double = 1_000
    /// The attendee floors the filter offers: "at least this many already in".
    static let filterAttendeeChoices = [2, 5, 10, 20]
    /// How many of the chosen sports the filter's section on the screen names before it counts the rest.
    static let filterLineSportsNamed = 2
    /// Where the filter's afternoon begins and where its evening begins, in the user's calendar.
    static let afternoonStartHour = 12
    static let eveningStartHour = 18

    /// How close to a stack's first spot an event must stand to join its pin, since overlapping pins left the one
    /// behind unselectable; geocoding one typed name twice lands at zero.
    static let mapStackRadiusMeters = 11.0
    /// How many pages the map's panel draws on each side of the shown one.
    static let mapPanelPagesDrawnAround = 2
    /// Decimals of the first spot that name a stack, so the same spot keeps its identity across reloads.
    static let mapStackDecimals = 4
    /// The most place suggestions the create form shows under the name field.
    static let placeSuggestionCount = 3
    /// The breath after the last keystroke before the geocoder is asked, and the shortest query worth asking for.
    static let placeSuggestionDebounce: Duration = .milliseconds(300)
    static let placeSuggestionMinimumQuery = 2
    /// Side of the area, in metres, the geocoder and the suggestions favour around the draft's spot or the user: about
    /// a metro area, so a venue name resolves nearby. Only a hint, so a typed city name still lands on the city.
    static let placeSearchRegionMeters: Double = 100_000
    /// How long a type-ahead ask may wait for MapKit's completer before answering with whatever has arrived, so a
    /// delegate callback that never comes cannot hold the field's task forever.
    static let placeSuggestionTimeout: Duration = .seconds(8)
}

nonisolated extension AppConfig.API.Paths {
    /// `GET`: the people the host or a participant may invite into the event, in the group invitee shape.
    static func eventInvitees(id: String) -> String {
        "\(event(id: id))/invitees"
    }

    /// `POST {userId}`: sends the invite; the invitee answers it from their inbox.
    static func eventInvites(id: String) -> String {
        "\(event(id: id))/invites"
    }
}

nonisolated extension AppConfig.Events.Creation {
    /// The finish time proposed when the host adds one: an hour past the start, a round default to edit from.
    static let proposedDuration: TimeInterval = .hour
    /// Wire room kept out of `locationNameMaxLength` for the address when only the spot is given and a detail line
    /// is typed: the reverse-geocoded name is capped to what the detail leaves, and the coordinates fallback
    /// (`AppBranding.Events.Create.coordinateFormat`) always fits this.
    static let locationNameSpotReserve = 24
}

nonisolated extension AppConfig.LaunchArguments {
    /// Makes the mock events serve two more games on the spot of an existing one, so a pin that stands for several
    /// things, and the pages of its panel, are walkable without a backend.
    static let mockSharedVenue = "-mock-shared-venue"
}
