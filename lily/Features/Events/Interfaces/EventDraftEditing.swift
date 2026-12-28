import Foundation

/// What the game's fields need from their view model beyond the shared sheet shell: the edit form
/// (`EventDraftForm`) and the creation wizard's pages draw the same fields over it.
protocol EventDraftEditing: DraftSubmitting where Issue == EventDraft.Issue {
    var draft: EventDraft { get set }
    /// The earliest start the date picker offers.
    var earliestStart: Date { get }
    /// The latest start, and the latest finish, the date pickers offer.
    var latestTime: Date { get }
    /// The earliest finish the date picker offers where the start lies before it: a game that began.
    var earliestFinish: Date { get }
    /// The capacities the stepper offers; a cap's floor on an edit is the people already in.
    var capacityRange: ClosedRange<Int> { get }
    /// The group the game is hosted in when the form may not change it, shown read-only.
    var lockedGroup: EventGroupRef? { get }
    /// The start of a game that began: shown as it is stored, with no picker to move it. `nil` while it may move.
    var fixedStart: Date? { get }
    var eligibleGroups: [EventGroupRef] { get }
    /// Whether the eligible-groups read has landed; until it has, nothing says the user has no group to host in.
    var hasLoadedGroups: Bool { get }
    /// Places answering to what is typed into the name field; picking one fills the name and the spot at once.
    func placeSuggestions(for query: String) async -> [PlaceSuggestion]
}

extension EventDraftEditing {
    /// An edit offers no group choice: the game's group cannot change, so there is nothing to list; only a create
    /// fills it.
    var eligibleGroups: [EventGroupRef] { [] }

    /// Only a create reads the groups store; every other flow has nothing pending.
    var hasLoadedGroups: Bool { true }

    /// Only an edit meets a game that began.
    var fixedStart: Date? { nil }
}
