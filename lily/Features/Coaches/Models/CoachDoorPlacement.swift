import Foundation

/// How Find offers the way into coaching to the caller it is drawn for.
nonisolated enum CoachDoorPlacement: Hashable, Sendable {
    /// Not offered: the caller is a coach, or the backend has not said yet that they are none.
    case hidden
    /// The card that stands first, above the search field.
    case card
    /// The quiet row under the list, once the card was put away.
    case row
}
