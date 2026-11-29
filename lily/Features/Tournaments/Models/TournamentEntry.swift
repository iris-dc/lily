import Foundation

/// One player of an entry: their id and the name snapshotted when they joined it.
nonisolated struct EntryMember: Hashable, Codable, Sendable {
    let userId: String
    let displayName: String
    /// The player's account was deleted (the deletion contract's tombstone, mapped by `Tombstone`): the stored
    /// `displayName` is the placeholder. Absent unless true.
    let deleted: Bool?
    /// Added by hand by the captain, under a name alone: no account behind the id, so no profile and no room row.
    /// Absent unless true.
    let manual: Bool?

    init(userId: String, displayName: String, deleted: Bool? = nil, manual: Bool? = nil) {
        self.userId = userId
        self.displayName = displayName
        self.deleted = deleted
        self.manual = manual
    }

    var isManual: Bool { manual == true }
}

/// One entry of a tournament: a player entered alone (named after themselves, their own captain) or a team its captain
/// named. Members are in join order, the captain first until they leave; `seed` is the entry's place in registration
/// order, which is the default seeding.
nonisolated struct TournamentEntry: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let tournamentId: String
    let name: String
    private(set) var captainUserId: String
    private(set) var members: [EntryMember]
    let seed: Int
    let status: EntryStatus
    let createdAt: Date

    init(id: String,
         tournamentId: String,
         name: String,
         captainUserId: String,
         members: [EntryMember],
         seed: Int,
         status: EntryStatus = .registered,
         createdAt: Date) {
        self.id = id
        self.tournamentId = tournamentId
        self.name = name
        self.captainUserId = captainUserId
        self.members = members
        self.seed = seed
        self.status = status
        self.createdAt = createdAt
    }

    var memberCount: Int { members.count }
    var isRegistered: Bool { status == .registered }

    func isFull(teamSize: Int) -> Bool {
        memberCount >= teamSize
    }

    func contains(userID: String?) -> Bool {
        userID != nil && members.contains { $0.userId == userID }
    }

    func isCaptain(_ userID: String?) -> Bool {
        userID != nil && captainUserId == userID
    }

    /// A teammate joined.
    func adding(_ member: EntryMember) -> TournamentEntry {
        var copy = self
        copy.members.append(member)
        return copy
    }

    /// A player left or was removed; the captaincy passes to the next account-holding member, never to a hand-added
    /// one. `nil` once no account-holding member remains: a team of placeholders has no owner, so the backend deletes
    /// the entry whole, like an emptied one.
    func removing(userID: String) -> TournamentEntry? {
        var copy = self
        copy.members.removeAll { $0.userId == userID }
        guard let next = copy.members.first(where: { !$0.isManual }) else { return nil }
        if copy.captainUserId == userID { copy.captainUserId = next.userId }
        return copy
    }

    /// The captaincy handed to `userID`, who leads the members like a fresh captain would (the backend keeps the
    /// captain first).
    func transferringCaptain(to userID: String) -> TournamentEntry {
        var copy = self
        copy.captainUserId = userID
        if let index = copy.members.firstIndex(where: { $0.userId == userID }) {
            copy.members.insert(copy.members.remove(at: index), at: 0)
        }
        return copy
    }

    /// The entry with `marker` read as `userID` wherever a fixture names them; the mock stores the caller as a marker.
    func replacingUser(_ marker: String, with userID: String?) -> TournamentEntry {
        guard let userID else { return self }
        var copy = self
        if captainUserId == marker { copy.captainUserId = userID }
        copy.members = members.map {
            $0.userId == marker
                ? EntryMember(userId: userID, displayName: $0.displayName, deleted: $0.deleted, manual: $0.manual)
                : $0
        }
        return copy
    }
}
