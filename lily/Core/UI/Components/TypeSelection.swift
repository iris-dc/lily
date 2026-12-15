import Foundation

/// What a type picker holds chosen: the three ways the app picks a type, as one pure rule, so every picker draws the
/// same entries chosen. The caller still owns the choice and what a tap does to it.
nonisolated enum TypeSelection: Equatable, Sendable {
    /// Exactly one type, always (an event's, a tournament's).
    case one(EventType)
    /// One type or none (a group's, Discover's filter); the "any" entry stands for none.
    case oneOrAny(EventType?)
    /// Any number of types (Explore's filter, the interests); the "any" entry stands for none of them.
    case many(Set<EventType>)

    /// The types held chosen.
    var types: Set<EventType> {
        switch self {
        case .one(let type): [type]
        case .oneOrAny(let type): Set([type].compactMap { $0 })
        case .many(let types): types
        }
    }

    /// Whether `entry` draws chosen; `nil` is the "any" entry, chosen while no type is.
    func isSelected(_ entry: EventType?) -> Bool {
        guard let entry else { return types.isEmpty }
        return types.contains(entry)
    }
}
