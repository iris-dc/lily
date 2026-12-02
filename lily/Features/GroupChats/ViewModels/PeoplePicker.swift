import Foundation
import Observation

/// The people a group chat may take and the caller's picks among them: the candidates the backend names, narrowed by
/// name as the caller types, each tapped in or out, `limit` at most. The new-chat sheet and the add-people sheet each
/// own one.
@Observable
final class PeoplePicker {
    private(set) var candidates: [InviteCandidate] = []
    /// The picked people, in the order they were picked.
    private(set) var pickedIDs: [String] = []
    private(set) var isLoading = false
    private(set) var loadFailed = false
    var query = ""
    /// The most people that may be picked.
    private(set) var limit: Int
    private var hasLoaded = false
    /// What the people are picked for, in log lines: ids only ("group chat c").
    private let purpose: String

    private let fetch: () async throws -> [InviteCandidate]
    private let errorCenter: ErrorCenter
    private let logger: any Logging

    init(limit: Int,
         purpose: String,
         errorCenter: ErrorCenter,
         logger: any Logging,
         fetch: @escaping () async throws -> [InviteCandidate]) {
        self.limit = limit
        self.purpose = purpose
        self.errorCenter = errorCenter
        self.logger = logger
        self.fetch = fetch
    }

    /// The candidates whose name contains the query, every one while the query is blank.
    var visible: [InviteCandidate] { candidates.matching(query) }

    var content: CandidateListContent {
        CandidateListContent(hasLoaded: hasLoaded,
                             loadFailed: loadFailed,
                             isEmpty: candidates.isEmpty,
                             hasMatches: !visible.isEmpty)
    }

    /// The search field is worth showing once there is someone to search among.
    var showsSearch: Bool { !candidates.isEmpty }

    var isFull: Bool { pickedIDs.count >= limit }

    func isPicked(_ candidate: InviteCandidate) -> Bool {
        pickedIDs.contains(candidate.userId)
    }

    /// A picked row can always be let go; another one fits while there is room.
    func canToggle(_ candidate: InviteCandidate) -> Bool {
        isPicked(candidate) || !isFull
    }

    func toggle(_ candidate: InviteCandidate) {
        if let index = pickedIDs.firstIndex(of: candidate.userId) {
            pickedIDs.remove(at: index)
        } else if !isFull {
            pickedIDs.append(candidate.userId)
        }
    }

    /// The chat's room changed under the sheet: the latest picks beyond what now fits are let go.
    func limit(to limit: Int) {
        self.limit = limit
        pickedIDs = Array(pickedIDs.prefix(limit))
    }

    /// The candidates as the backend sees them now; a failure keeps what is shown and reaches the popup. A pick the
    /// fresh list no longer names is let go, so nobody is sent who cannot be picked.
    func load() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            candidates = try await fetch()
            let known = Set(candidates.map(\.userId))
            pickedIDs.removeAll { !known.contains($0) }
            hasLoaded = true
            loadFailed = false
            logger.debug(.groups, "Loaded \(candidates.count) people for \(purpose)")
        } catch {
            guard !AppError.isCancellation(error) else { return }
            loadFailed = true
            logger.error(.groups, "Loading the people for \(purpose) failed: \(error)")
            errorCenter.report(error)
        }
    }
}
