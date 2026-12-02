import Foundation

/// The group chat of a mock run: "Friday padel", started by Noor, with the caller in it as a member, so the member's
/// side of a chat (the info screen, leaving) is there from the start; and the one place the mock spells out a group
/// chat's fixed shape, which the chats made in the run come from too.
nonisolated enum MockGroupChatFixtures {
    static let fridayPadelID = "mock-chat-friday"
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
        let createdAt = now.addingTimeInterval(-createdDaysAgo * .day)
        let owner = GroupMember(userId: MockGroupFixtures.memberID(for: ownerName),
                                displayName: ownerName,
                                role: .owner,
                                joinedAt: createdAt)
        return [owner] + otherMembers.map {
            GroupMember(userId: MockGroupFixtures.memberID(for: $0), displayName: $0, role: .member, joinedAt: createdAt)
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
}
