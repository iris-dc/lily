import Foundation
@testable import lily

/// The team-management writes of the fake: add a player by hand and move the captaincy, changing the stored detail
/// the way the backend would.
extension FakeTournamentRepository {
    struct AddedMember: Equatable {
        let id: String
        let entryID: String
        let name: String
    }

    struct CaptainChange: Equatable {
        let id: String
        let entryID: String
        let userID: String
    }

    /// The captain adds a player by name: a manual member with no account behind the id.
    func addMember(id: String, entryID: String, name: String) async throws -> TournamentEntry {
        addedMembers.append(AddedMember(id: id, entryID: entryID, name: name))
        try throwIfScripted()
        let detail = try stored(id)
        guard let index = detail.entries.firstIndex(where: { $0.id == entryID }) else { throw AppError.entryNotFound }
        entrySequence += 1
        var entries = detail.entries
        entries[index] = entries[index].adding(EntryMember(userId: "manual#\(entrySequence)", displayName: name, manual: true))
        store(detail.replacing(entries: entries))
        try throwLostAnswer()
        return entries[index]
    }

    /// The captaincy moves to the member, who leads the roster like the backend keeps them.
    func makeCaptain(id: String, entryID: String, userID: String) async throws -> TournamentEntry {
        captainChanges.append(CaptainChange(id: id, entryID: entryID, userID: userID))
        try throwIfScripted()
        let detail = try stored(id)
        guard let index = detail.entries.firstIndex(where: { $0.id == entryID }) else { throw AppError.entryNotFound }
        var entries = detail.entries
        entries[index] = entries[index].transferringCaptain(to: userID)
        store(detail.replacing(entries: entries))
        try throwLostAnswer()
        return entries[index]
    }
}
