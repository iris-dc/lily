import Foundation
import Testing
@testable import lily

/// The mock's group chats mirror the backend's rules, over the shared group mock.
@MainActor
struct MockGroupChatRepositoryTests {
    private let outOfReach = AppError.overtaken(.personOutOfReach)
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let groups: MockGroupRepository
    private let chats: MockGroupChatRepository
    private let marta = MockGroupFixtures.memberID(for: "Marta")
    private let jonas = MockGroupFixtures.memberID(for: "Jonas")
    private let aiko = MockGroupFixtures.memberID(for: "Aiko")
    private let friday = MockGroupChatFixtures.fridayPadelID

    init() {
        groups = MockGroupRepository(identity: identity, logger: logger)
        chats = MockGroupChatRepository(groups: groups, identity: identity, logger: logger)
    }

    private func draft(name: String = "Sunday five", _ memberIDs: [String]? = nil) -> GroupChatDraft {
        GroupChatDraft(name: name, memberIDs: memberIDs ?? [marta, jonas])
    }

    @Test func createMakesAPrivateChatTheCallerOwnsWithThePeopleInIt() async throws {
        let draft = draft()

        let chat = try await chats.create(draft)

        #expect(chat.id == draft.clientId && chat.isGroupChat && chat.name == "Sunday five" && !chat.isPublic)
        #expect(chat.role == .owner && chat.memberCount == 3 && chat.maxMembers == 50 && chat.lastMessageId == nil)
        #expect(!chat.membersCanCreateEvents && chat.membersCanInvite)
        let roster = try await groups.members(id: chat.id)
        #expect(roster.map(\.role) == [.owner, .member, .member])
        #expect(Set(roster.map(\.displayName)) == ["You", "Marta", "Jonas"])
        let mine = try await groups.groups(in: .mine, cursor: nil, near: nil).items
        #expect(mine.first?.id == chat.id, "created now, so it leads Mine")
        let line = try #require(logger.messages(in: .groups, at: .info).last)
        #expect(line.contains(chat.id) && !line.contains("Sunday five") && !line.contains("Marta"))
    }

    /// A repeat is judged by the name and the people the chat was created with, however they were typed or ordered
    /// and whatever the chat was renamed to since; other details under the id are a reused id.
    @Test func aRepeatAnswersTheSameChatAndOtherDetailsAreAReusedId() async throws {
        let draft = draft()
        let chat = try await chats.create(draft)

        #expect(try await chats.create(draft) == chat)
        var respelled = draft
        respelled.name = " Sunday five "
        respelled.memberIDs.reverse()
        #expect(try await chats.create(respelled) == chat, "the same name and people, typed and picked another way")
        let renamed = try await chats.rename(id: chat.id, to: "Sunday six")
        #expect(try await chats.create(draft) == renamed, "a repeat after a rename still answers the chat")

        var other = draft
        other.name = "Monday five"
        await #expect(throws: AppError.createIdReused) { try await chats.create(other) }
        var grown = draft
        grown.memberIDs.append(aiko)
        await #expect(throws: AppError.createIdReused) { try await chats.create(grown) }
        #expect(try await groups.groups(in: .mine, cursor: nil, near: nil).items.count(where: \.isGroupChat) == 2)
    }

    /// What the backend answers 400 is the route's failure; an unknown person is not found; an id another room holds
    /// is taken, whoever was picked, since a held id is judged first; a guest is the 401.
    @Test func createRefusesWhatTheBackendRefusesInItsOrder() async throws {
        await #expect(throws: AppError.groupChatCreationFailed) { try await chats.create(draft(name: "ab")) }
        await #expect(throws: AppError.groupChatCreationFailed) { try await chats.create(draft([marta])) }
        await #expect(throws: AppError.groupChatCreationFailed) { try await chats.create(draft([marta, marta])) }
        await #expect(throws: AppError.groupChatCreationFailed) {
            try await chats.create(draft([marta, TestFixtures.user.id]))
        }
        await #expect(throws: outOfReach) { try await chats.create(draft([marta, "mock-user-nobody"])) }
        let taken = GroupChatDraft(clientId: MockGroupFixtures.kickersID, name: "Sunday five", memberIDs: [marta, jonas])
        await #expect(throws: AppError.groupChatCreationFailed) { try await chats.create(taken) }
        let takenWithAStranger = GroupChatDraft(clientId: MockGroupFixtures.kickersID,
                                                name: "Sunday five",
                                                memberIDs: [marta, "mock-user-nobody"])
        await #expect(throws: AppError.groupChatCreationFailed) { try await chats.create(takenWithAStranger) }
        identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired) { try await chats.create(draft()) }
    }

    /// The cap counts the chats the caller owns, never the ones other people put them into, and comes before the
    /// people are looked up; a repeat of a create that landed is never refused by it, and deleting a chat frees a place.
    @Test func theCapRefusesANewChatAndNeverARepeat() async throws {
        let own = draft()
        _ = try await chats.create(own)
        addChats(AppConfig.GroupChats.maxChats, heldAs: .member)
        let second = draft()
        #expect(try await chats.create(second).id == second.clientId)
        addChats(AppConfig.GroupChats.maxChats - 2, heldAs: .owner)

        await #expect(throws: AppError.groupChatLimit) { try await chats.create(draft()) }
        await #expect(throws: AppError.groupChatLimit) { try await chats.create(draft([marta, "mock-user-nobody"])) }
        #expect(try await chats.create(own).id == own.clientId)
        _ = try await groups.delete(id: second.clientId)
        let freed = draft()
        #expect(try await chats.create(freed).id == freed.clientId)
    }

    private func addChats(_ count: Int, heldAs role: MemberRole) {
        let now = Date.now
        for index in 0..<count {
            groups.groups.append(MockGroupChatFixtures.chat(id: "mock-chat-\(role.rawValue)-\(index)",
                                                            name: "Filler",
                                                            ownerName: "Noor",
                                                            memberCount: 3,
                                                            membership: GroupMembership(role: role, joinedAt: now)))
        }
    }

    @Test func aDeletedChatsIdStaysTaken() async throws {
        let draft = draft()
        _ = try await chats.create(draft)
        _ = try await groups.delete(id: draft.clientId)

        await #expect(throws: AppError.groupChatCreationFailed) { try await chats.create(draft) }
    }

    /// Whoever the picker offers can be put in a chat, wherever the caller knows them from.
    @Test func everyCandidateCanBePicked() async throws {
        let candidates = try await chats.candidates(chatID: nil)
        try #require(AppConfig.GroupChats.pickedRange.contains(candidates.count))

        let chat = try await chats.create(draft(candidates.map(\.userId)))

        #expect(chat.memberCount == candidates.count + 1)
        let names = Set(try await groups.members(id: chat.id).map(\.displayName))
        #expect(names.isSuperset(of: candidates.map(\.displayName)))
    }

    /// Everyone the caller shares a group, a room or a game with, by name, never the caller; for a chat, minus its
    /// members.
    @Test func candidatesAreTheCallersPoolMinusTheChatsMembers() async throws {
        let everyone = try await chats.candidates(chatID: nil)
        let names = everyone.map(\.displayName)

        #expect(names == names.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending })
        #expect(names.contains("Marta") && names.contains("Noor") && names.contains("Tom"))
        #expect(!everyone.contains { $0.userId == TestFixtures.user.id } && everyone.allSatisfy { !$0.isInvited })
        #expect(Set(everyone.map(\.userId)).count == everyone.count, "one person, one row")

        let addable = try await chats.candidates(chatID: friday)
        let inChat = Set(MockGroupChatFixtures.fridayPadelRoster(now: .now).map(\.userId))
        #expect(addable.allSatisfy { !inChat.contains($0.userId) })
        #expect(addable.count == everyone.count - inChat.count)
    }

    @Test func candidatesOfARoomThatIsNoChatOrNotTheCallersAreRefused() async throws {
        await #expect(throws: AppError.groupChatPeopleUnavailable) {
            try await chats.candidates(chatID: MockGroupFixtures.kickersID)
        }
        await #expect(throws: AppError.groupNotFound) { try await chats.candidates(chatID: MockGroupFixtures.climbingID) }
        await #expect(throws: AppError.notAMember) { try await chats.candidates(chatID: MockGroupFixtures.basketballID) }
        identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired) { try await chats.candidates(chatID: nil) }
    }

    @Test func addPutsNewPeopleInAndSkipsWhoIsThere() async throws {
        let tom = MockGroupFixtures.memberID(for: "Tom")

        let grown = try await chats.add(userIDs: [marta, tom], to: friday)

        #expect(grown.memberCount == 5 && grown.role == .member, "Tom was in already")
        #expect(try await groups.members(id: friday).contains { $0.userId == marta && $0.role == .member })
        #expect(try await chats.add(userIDs: [marta, tom], to: friday).memberCount == 5, "a repeat changes nothing")
        #expect(try await groups.group(id: friday).memberCount == 5)
    }

    @Test func addRefusesWhoDoesNotFitAnUnknownPersonAndAnotherKindOfRoom() async throws {
        let nearlyFull = try await chats.create(draft())
        groups.store(nearlyFull.updatingMembership(nearlyFull.membership, memberCount: 49))
        let tom = MockGroupFixtures.memberID(for: "Tom")

        await #expect(throws: AppError.groupChatFull) { try await chats.add(userIDs: [aiko, tom], to: nearlyFull.id) }
        #expect(try await chats.add(userIDs: [aiko], to: nearlyFull.id).memberCount == 50, "one still fits")
        await #expect(throws: AppError.groupChatFull) { try await chats.add(userIDs: [tom], to: nearlyFull.id) }
        await #expect(throws: outOfReach) { try await chats.add(userIDs: ["mock-user-nobody"], to: friday) }
        await #expect(throws: AppError.groupChatUpdateFailed) { try await chats.add(userIDs: [], to: friday) }
        await #expect(throws: AppError.groupChatUpdateFailed) { try await chats.add(userIDs: [TestFixtures.user.id], to: friday) }
        let ownGroup = MockGroupFixtures.kickersID
        let strangers = MockGroupFixtures.climbingID
        await #expect(throws: AppError.groupChatUpdateFailed) { try await chats.add(userIDs: [aiko], to: ownGroup) }
        await #expect(throws: AppError.groupNotFound) { try await chats.add(userIDs: [aiko], to: strangers) }
        await #expect(throws: AppError.groupChatUpdateFailed) { try await chats.add(userIDs: [], to: strangers) }
    }

    @Test func onlyTheOwnerRenames() async throws {
        let own = try await chats.create(draft())

        #expect(try await chats.rename(id: own.id, to: " Sunday six ").name == "Sunday six")
        #expect(try await groups.group(id: own.id).name == "Sunday six")
        await #expect(throws: AppError.groupChatUpdateFailed) { try await chats.rename(id: own.id, to: "ab") }
        await #expect(throws: AppError.groupChatUpdateFailed) { try await chats.rename(id: friday, to: "Padel") }
        let ownGroup = MockGroupFixtures.padelID
        await #expect(throws: AppError.groupChatUpdateFailed) { try await chats.rename(id: ownGroup, to: "Padel") }
        #expect(try await groups.group(id: friday).name == "Friday padel")
    }

    /// A chat shares leaving, removing and deleting with a group and refuses the rest of the group routes.
    @Test func aChatKeepsOnlyTheGroupRoutesItShares() async throws {
        let own = try await chats.create(draft())

        await #expect(throws: AppError.insufficientRole) { try await groups.update(id: own.id, .fixture()) }
        await #expect(throws: AppError.insufficientRole) { try await groups.join(id: own.id) }
        await #expect(throws: AppError.insufficientRole) { try await groups.bans(id: own.id) }
        await #expect(throws: AppError.insufficientRole) { try await groups.unban(id: own.id, userID: marta) }
        await #expect(throws: AppError.insufficientRole) { try await groups.setRole(id: own.id, userID: marta, .admin) }
        await #expect(throws: AppError.insufficientRole) { try await groups.setRole(id: own.id, userID: marta, .banned) }
        await #expect(throws: AppError.ownerCannotLeave) { try await groups.leave(id: own.id) }
        let tom = MockGroupFixtures.memberID(for: "Tom")
        await #expect(throws: AppError.insufficientRole) { try await groups.remove(id: friday, userID: tom) }

        let smaller = try await groups.remove(id: own.id, userID: marta)
        #expect(smaller.memberCount == 2 && smaller.channelEpoch == 2 && smaller.role == .owner)
        #expect(try await groups.delete(id: own.id).isDeleted)

        let left = try await groups.leave(id: friday)
        #expect(!left.isMember && left.memberCount == 3)
        await #expect(throws: AppError.groupNotFound) { try await groups.group(id: friday) }
    }

    /// A chat is no community: Discover never lists it, while its people know each other through it. The pool names
    /// the first room shared with a person, and the newest chat is Mine's first.
    @Test func aChatIsOnChatsOnlyAndItsPeopleKnowEachOtherThroughIt() async throws {
        let mine = try await groups.groups(in: .mine, cursor: nil, near: nil).items
        let discover = try await groups.groups(in: .discover(query: nil, type: nil), cursor: nil, near: nil).items
        #expect(mine.contains { $0.id == friday } && !discover.contains { $0.isGroupChat })
        #expect(!mine.filter(\.isCommunity).contains { $0.id == friday })

        let before = try #require(try await chats.candidates(chatID: nil).first { $0.userId == marta })
        #expect(before.viaName == "Kreuzberg Kickers")
        _ = try await chats.create(draft(name: "With Marta"))

        let after = try #require(try await chats.candidates(chatID: nil).first { $0.userId == marta })
        #expect(after.via == .group && after.viaName == "With Marta")
    }

    /// The fixture chat has a thread; one made in the run starts empty, whatever the generic rooms hold.
    @Test func aChatMadeInTheRunStartsEmpty() async throws {
        let now = Date.now
        let fixture = try await groups.group(id: friday)
        let made = try await chats.create(draft())

        let fixtureRows = MockChatFixtures.messages(in: fixture, callerID: "u", callerName: "You", now: now)
        #expect(fixtureRows.count == MockChatFixtures.groupChatLines.count && fixtureRows.last?.id == fixture.lastMessageId)
        let voices = Set(fixtureRows.map(\.senderName))
        #expect(voices == ["Noor", "Tom", "Ines", "You"], "the thread is its members', not a community's")
        #expect(fixtureRows.last?.sentAt == fixture.lastMessageAt)
        #expect(MockChatFixtures.messages(in: made, callerID: "u", callerName: "You", now: now).isEmpty)
    }
}
