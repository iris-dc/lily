import Foundation
@testable import lily

/// The team-management write of the fake: add a player by hand, changing the stored detail the way the backend
/// would.
extension FakeTournamentRepository {
    struct AddedMember: Equatable {
        let id: String
        let entryID: String
        let name: String
        let clientMemberID: String
    }

    /// The captain adds a player by name: a manual member with no account, stored under the id the add chose, so
    /// the same add sent again answers the team as it stands.
    func addMember(id: String, entryID: String, name: String, clientMemberID: String) async throws -> TournamentEntry {
        addedMembers.append(AddedMember(id: id, entryID: entryID, name: name, clientMemberID: clientMemberID))
        try throwIfScripted()
        let detail = try stored(id)
        guard let index = detail.entries.firstIndex(where: { $0.id == entryID }) else { throw AppError.entryNotFound }
        let memberID = EntryMember.manualID(forClientMemberID: clientMemberID)
        var entries = detail.entries
        if !entries[index].contains(userID: memberID) {
            entries[index] = entries[index].adding(EntryMember(userId: memberID, displayName: name, manual: true))
            store(detail.replacing(entries: entries))
        }
        try throwLostAnswer()
        return entries[index]
    }
}
