import Foundation

#if DEBUG
/// The group chats of a mock run: "Friday padel", started by Noor, with the caller in it as a member, so the member's
/// side of a chat (the info screen, leaving) is there from the start; and two the caller is not in, each behind an
/// invite link with a fixed token, so a launch opened with one (`-open-url`) walks the join: "Morning runners", Aiko's,
/// with room, and "City league", Dev's, full. Also the one place the mock spells out a group chat's fixed shape,
/// which the chats made in the run come from too.
nonisolated enum MockGroupChatFixtures {
    static let fridayPadelID = "mock-chat-friday"
    static let morningRunnersID = "mock-chat-runners"
    static let cityLeagueID = "mock-chat-league"
    static let fridayPadelToken = "MockFridayPadelInvite1"
    static let morningRunnersToken = "MockMorningRunnersLink"
    static let cityLeagueToken = "MockFullChatInviteLink"
    /// The link each fixture chat starts with, as its owner asked for it; a launch opened with one joins by it
    /// however many links the run asks for after.
    static var inviteLinks: [String: [MockInviteLink]] {
        let tokens = [fridayPadelID: (fridayPadelToken, ownerName),
                      morningRunnersID: (morningRunnersToken, "Aiko"),
                      cityLeagueID: (cityLeagueToken, "Dev")]
        return tokens.mapValues { [MockInviteLink(token: $0.0, askedBy: MockGroupFixtures.memberID(for: $0.1))] }
    }
    /// The bytes behind a token the mock issues: 128 bits, as the backend's.
    static let inviteTokenBytes = 16
    /// The chats the caller is not in, with their people, the owner first.
    private static let outsiders: [Outsider] = [
        Outsider(id: morningRunnersID, name: "Morning runners", people: ["Aiko", "Sam", "Noor"], memberCount: 3, daysAgo: 12),
        Outsider(id: cityLeagueID,
                 name: "City league",
                 people: ["Dev", "Luca", "Ayşe"],
                 memberCount: AppConfig.GroupChats.memberRange.upperBound,
                 daysAgo: 40),
    ]
    private static let fridayPadelName = "Friday padel"
    private static let ownerName = "Noor"
    private static let otherMembers = ["Tom", "Ines"]
    private static let createdDaysAgo = 20.0
    /// Quieter than every community with a thread, so it sits under them on Chats.
    private static let lastMessageHoursAgo = 96.0

    /// The fixture chat as Mine lists it: read, four people.
    static func fridayPadel(now: Date) -> SportGroup {
        let createdAt = now.addingTimeInterval(-createdDaysAgo * .day)
        let newest = MockChatFixtures.newestMessageID(for: fridayPadelID)
        return chat(id: fridayPadelID,
                    name: fridayPadelName,
                    ownerName: ownerName,
                    memberCount: otherMembers.count + 2,
                    membership: GroupMembership(role: .member, joinedAt: createdAt, lastReadMessageId: newest),
                    lastMessageId: newest,
                    lastMessageAt: now.addingTimeInterval(-lastMessageHoursAgo * .hour))
    }

    /// The fixture chat's other members, its owner first.
    static func fridayPadelRoster(now: Date) -> [GroupMember] {
        roster(of: [ownerName] + otherMembers, since: now.addingTimeInterval(-createdDaysAgo * .day))
    }

    /// Every fixture chat, the caller's first; the others carry no membership, so Mine never lists them.
    static func chats(now: Date) -> [SportGroup] {
        [fridayPadel(now: now)] + outsiders.map { outsider in
            // Shaped from its creation like any chat, then without a row for the caller.
            chat(id: outsider.id,
                 name: outsider.name,
                 ownerName: outsider.people[0],
                 memberCount: outsider.memberCount,
                 membership: GroupMembership(role: .member, joinedAt: outsider.createdAt(now: now)))
                .updatingMembership(nil, memberCount: outsider.memberCount)
        }
    }

    /// The people of a fixture chat other than the caller; `nil` for an id that is no fixture chat's.
    static func roster(for chatID: String, now: Date) -> [GroupMember]? {
        if chatID == fridayPadelID { return fridayPadelRoster(now: now) }
        return outsiders.first { $0.id == chatID }.map { roster(of: $0.people, since: $0.createdAt(now: now)) }
    }

    private static func roster(of names: [String], since createdAt: Date) -> [GroupMember] {
        names.enumerated().map { index, name in
            GroupMember(userId: MockGroupFixtures.memberID(for: name),
                        displayName: name,
                        role: index == 0 ? .owner : .member,
                        joinedAt: createdAt)
        }
    }

    /// A group chat as the backend shapes one: private, no description, type or place, hosting nothing, its people
    /// added by any member, `AppConfig.GroupChats.memberRange`'s upper bound as its size. The caller has been in it
    /// from its creation (its creator, or one of the people it started with), so it dates from their row.
    static func chat(id: String,
                     name: String,
                     ownerName: String,
                     memberCount: Int,
                     membership: GroupMembership,
                     lastMessageId: String? = nil,
                     lastMessageAt: Date? = nil) -> SportGroup {
        SportGroup(id: id,
                   name: name,
                   visibility: .private,
                   ownerName: ownerName,
                   memberCount: memberCount,
                   maxMembers: AppConfig.GroupChats.memberRange.upperBound,
                   membersCanCreateEvents: false,
                   membersCanInvite: true,
                   lastMessageId: lastMessageId,
                   lastMessageAt: lastMessageAt,
                   createdAt: membership.joinedAt,
                   membership: membership,
                   kind: .groupChat)
    }

    /// A fixture chat the caller is not in: its people (the owner first) and how many the chat counts.
    private struct Outsider {
        let id: String
        let name: String
        let people: [String]
        let memberCount: Int
        let daysAgo: Double

        func createdAt(now: Date) -> Date {
            now.addingTimeInterval(-daysAgo * .day)
        }
    }
}

/// A link of a mock chat that joins: its token, and who asked for it.
nonisolated struct MockInviteLink: Hashable, Sendable {
    let token: String
    let askedBy: String
}
#endif
