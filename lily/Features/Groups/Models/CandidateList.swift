import Foundation

/// What a people sheet shows under its title: the invite sheet's list and a group chat's picker share the states.
nonisolated enum CandidateListContent: Equatable, Sendable {
    case loading, failed, nobody, noMatches, people

    /// Until the candidates answered the sheet spins, or offers a retry after a failure; then nobody at all, nobody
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
}

nonisolated extension [InviteCandidate] {
    /// The candidates whose name contains the query (case and diacritics aside), every one while the query is blank.
    func matching(_ query: String) -> [InviteCandidate] {
        let needle = query.trimmingCharacters(in: .whitespaces)
        guard !needle.isEmpty else { return self }
        return filter { $0.displayName.localizedStandardContains(needle) }
    }
}
