import Foundation

/// One thing a pin of the Explore map stands for: a game or a tournament.
nonisolated enum MapEntry: Identifiable, Equatable, Sendable {
    case event(SportEvent)
    case tournament(Tournament)

    /// Unique across both kinds: a game and a tournament are different rows and may share an id.
    var id: String {
        switch self {
        case .event(let event): "event:\(event.id)"
        case .tournament(let tournament): "tournament:\(tournament.id)"
        }
    }

    var location: EventLocation {
        switch self {
        case .event(let event): event.location
        case .tournament(let tournament): tournament.location
        }
    }

    var title: String {
        switch self {
        case .event(let event): event.title
        case .tournament(let tournament): tournament.name
        }
    }

    /// The pin's glyph: the sport for a game, the trophy for a tournament, so the two are told apart on the map.
    var symbolName: String {
        switch self {
        case .event(let event): event.type.symbolName
        case .tournament: DesignTokens.Symbols.tournament
        }
    }
}
