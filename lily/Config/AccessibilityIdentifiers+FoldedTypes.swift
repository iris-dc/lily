import Foundation

/// The folded type pickers of the group form and the coach's profile page (`FoldedTypePicker`), and Discover's
/// dropdown panel.
nonisolated extension AccessibilityIdentifiers {
    /// The panel a type filter's toolbar button drops down (`DropdownPanel`), as a whole.
    static let filterPanel = "filter-panel"

    /// The group form's type: "Any type", the search, the fold's toggle and one entry per offered type
    /// ("create-group-type-football").
    static let createGroupTypeAny = "create-group-type-any"
    static let createGroupTypeSearch = "create-group-type-search"
    static let createGroupTypeExpand = "create-group-type-expand"
    static func createGroupType(_ type: EventType) -> String {
        "create-group-type-\(type.wireName)"
    }

    /// The coach's sports on the profile page: the search and the fold's toggle; the entries are `interest(_:)`.
    static let coachSportsSearch = "coach-sports-search"
    static let coachSportsExpand = "coach-sports-expand"
}
