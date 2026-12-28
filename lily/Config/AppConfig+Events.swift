import Foundation

nonisolated extension AppConfig.Events {
    /// The distance slider's reach, in kilometres, and the notch it moves by.
    static let filterRadiusRangeKilometers: ClosedRange<Double> = 5...150
    /// Laurel's `ranking.read-radius-km`: how far around a position a listing reads. The filter's far end is held
    /// to it by a test, since a slider that went further would promise more than a listing reads.
    static let backendReadRadiusKilometers: Double = 150
    /// The rows asked for in one page of the caller's own games (`scope=joined` and `scope=past`): Laurel's
    /// `events.joined-page-size` and `past-page-size`, the most it answers whatever is asked.
    static let ownGamesPageSize = 50
    /// The requests one ask of such a list may cost: the page asked for and, while the pages read hold no game and
    /// name a next one, three more (a page may be empty: a deleted game's row, a game that is no longer there).
    static let pageRequestsPerAsk = 4
    /// How long a game the caller just joined, made or left stands over a list's answer: Laurel's index of a
    /// person's games follows a write a moment late, so a list read right after may not show it yet.
    static let ownWriteGrace: TimeInterval = 10
    /// How often one event's start may change within a day (Laurel's `events.max-start-moves-per-day`): each
    /// move is copied onto every participant's row, so the next one is a 429 until the oldest is a day old.
    static let maxStartMovesPerDay = 6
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
    /// How long a submit waits for the name of a spot set on the map: the form takes no touches meanwhile, so a
    /// geocoder that does not answer must not hold it; the coordinates stand in for the name then.
    static let placeNameTimeout: Duration = .seconds(5)
}

nonisolated extension AppConfig.API.Paths {
    /// `DELETE`: the host takes one person out of their own game.
    static func participant(eventId: String, userID: String) -> String {
        "\(participants(eventId: eventId))/\(userID)"
    }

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
    /// Makes the mock events serve one game the caller hosts with other people in it, so the host's side of a
    /// roster is walkable without a backend: the mock's one actor otherwise hosts only what they create, alone.
    static let mockHostedGame = "-mock-hosted-game"
    /// The same game, begun an hour ago: the edit of a game that began (its start shown, not offered) is walkable.
    static let mockBegunGame = "-mock-begun-game"
}
