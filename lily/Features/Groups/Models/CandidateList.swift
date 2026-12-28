import Foundation

/// What a people sheet shows under its title: the invite sheet's list and a group chat's picker share the states.
nonisolated enum CandidateListContent: Equatable, Sendable {
    case loading, failed, nobody, noMatches, people
    /// The target itself takes no invites from the caller: its own words stand where the list would, since no
    /// retry and no connection changes them.
    case closed(ErrorMessage)

    /// Until the candidates answered the sheet waits, or offers a retry after a failure; then nobody at all, nobody
    /// under the typed name, or the rows.
    init(hasLoaded: Bool, loadFailed: Bool, isEmpty: Bool, hasMatches: Bool) {
        if !hasLoaded {
            self = loadFailed ? .failed : .loading
        } else if isEmpty {
            self = .nobody
        } else {
            self = hasMatches ? .people : .noMatches
        }
    }

    /// What the sheet fades on: the answer arriving, never a typed name turning the rows into "no matches" and
    /// back, which would take the search field's focus with it.
    var phase: LoadPhase {
        switch self {
        case .loading: .waiting
        case .failed: .failed
        case .closed: .gone
        case .nobody, .noMatches, .people: .arrived
        }
    }
}

nonisolated extension [InviteCandidate] {
    /// The candidates whose name contains the query (case and diacritics aside), every one while the query is blank.
    func matching(_ query: String) -> [InviteCandidate] {
        let needle = query.trimmingCharacters(in: .whitespaces)
        guard !needle.isEmpty else { return self }
        return filter { $0.displayName.localizedStandardContains(needle) }
    }
}
