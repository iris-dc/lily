import Foundation
@testable import lily

/// The room's routes of the fake: every call is recorded and answers `204` unless a failure is scripted. The fake
/// holds no room; who is in it is the group fake's to say (`FakeGroupRepository.result`), as the backend's room is
/// a group of its own. It does hold the organiser's removals that stand, which the backend lists.
extension FakeTournamentRepository {
    /// One call of a room route: which, and whom it named.
    struct RoomWrite: Equatable {
        enum Kind: Equatable {
            case leave
            case remove
            case rejoin
            case allowBack
        }

        let kind: Kind
        let id: String
        let userID: String
    }

    func leaveRoom(id: String, userID: String) async throws {
        try write(.leave, id: id, userID: userID)
    }

    /// The removal stands from the commit on, lost answer or not, under the name the roster carries.
    func removeFromRoom(id: String, userID: String) async throws {
        try write(.remove, id: id, userID: userID) { [self] detail in
            guard !removals.contains(where: { $0.userId == userID }) else { return }
            let name = detail.entries.flatMap(\.members).first { $0.userId == userID }?.displayName ?? userID
            removals.insert(RoomRemoval(userId: userID, displayName: name, leftAt: Self.removalMoment), at: 0)
        }
    }

    func roomRemovals(id: String) async throws -> [RoomRemoval] {
        removalListReads += 1
        if let removalsError { throw removalsError }
        _ = try stored(id)
        return removals
    }

    func allowBackIntoRoom(id: String, userID: String) async throws {
        try write(.allowBack, id: id, userID: userID) { [self] _ in
            removals.removeAll { $0.userId == userID }
        }
    }

    /// When the fake's removals were made: a fixed moment, so a test compares whole values.
    static let removalMoment = Date(timeIntervalSince1970: 1_799_000_000)

    func rejoinRoom(id: String, userID: String) async throws {
        try write(.rejoin, id: id, userID: userID)
    }

    /// A lost answer is thrown after the call counted and committed, as a commit whose answer never arrived.
    private func write(_ kind: RoomWrite.Kind,
                       id: String,
                       userID: String,
                       committing commit: (TournamentDetail) -> Void = { _ in }) throws {
        roomWrites.append(RoomWrite(kind: kind, id: id, userID: userID))
        try throwIfScripted()
        commit(try stored(id))
        try throwLostAnswer()
    }
}
