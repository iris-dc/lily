import Foundation

/// One page of the inbox, ascending by id, as `GET /api/me/inbox` answers it. `hasMore` points to older items and
/// `nextBefore` is the id to page before for them; `lastReadId` is the caller's read marker as the backend holds it.
/// The items are read row by row: one this build cannot read is left out of the page (`LossyRows`), so a notice
/// about a game with a date the app cannot parse never costs the caller their inbox.
nonisolated struct InboxPage: Hashable, Codable, Sendable {
    let items: [InboxItem]
    let hasMore: Bool
    let nextBefore: String?
    let lastReadId: String?

    private enum CodingKeys: String, CodingKey {
        case items, hasMore, nextBefore, lastReadId
    }

    init(items: [InboxItem], hasMore: Bool = false, nextBefore: String? = nil, lastReadId: String? = nil) {
        self.items = items
        self.hasMore = hasMore
        self.nextBefore = nextBefore
        self.lastReadId = lastReadId
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(items: try container.decodeRows(InboxItem.self, forKey: .items),
                  hasMore: try container.decode(Bool.self, forKey: .hasMore),
                  nextBefore: try container.decodeIfPresent(String.self, forKey: .nextBefore),
                  lastReadId: try container.decodeIfPresent(String.self, forKey: .lastReadId))
    }
}

/// Answer of `POST /api/me/inbox/{itemId}/accept`: the item as accepted, and what it let the caller into: the group
/// (membership included) for a group invite, the tournament for a tournament invite (`myEntryId` set when the accept
/// entered the caller; absent for a team tournament, where the caller picks or names a team on the detail), or the
/// event the accept joined for an event invite.
nonisolated struct InviteAcceptance: Hashable, Codable, Sendable {
    let item: InboxItem
    let group: SportGroup?
    let tournament: Tournament?
    let event: SportEvent?

    init(item: InboxItem, group: SportGroup? = nil, tournament: Tournament? = nil, event: SportEvent? = nil) {
        self.item = item
        self.group = group
        self.tournament = tournament
        self.event = event
    }
}

/// Answer of `POST /api/me/inbox/{itemId}/decline`.
nonisolated struct InviteDeclination: Hashable, Codable, Sendable {
    let item: InboxItem
}

/// Body of `PUT /api/me/inbox/read`.
nonisolated struct InboxReadPayload: Encodable, Equatable, Sendable {
    let itemId: String
}

/// Answer of `PUT /api/me/inbox/read`; the marker is monotonic, so an older id answers where it already stood.
nonisolated struct InboxReadMarker: Hashable, Codable, Sendable {
    let lastReadId: String
}
