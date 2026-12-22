import Foundation
import Testing
@testable import lily

/// The mock's behaviour the UI tests and previews lean on: the fixtures of plan 8.5 and the backend's refusals.
@MainActor
struct MockGroupRepositoryTests {
    let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    let logger = SpyLogger()

    func makeRepository() -> MockGroupRepository {
        MockGroupRepository(identity: identity, logger: logger)
    }

    /// The three joined groups, the conversation with Marta, the three tournament rooms the caller is in, the three
    /// pre-joined event rooms and the fixture group chat, most recently active first, as the backend orders Mine; the
    /// group chat sits under the communities with a thread, the silent rooms deeper (the Tempelhof Sevens, the event
    /// rooms, then the older Kickers Cup room), and none of them is unread, so the badge's pins stay.
    @Test func mineHoldsTheJoinedGroupsTheConversationAndTheRoomsMostRecentlyActiveFirst() async throws {
        let mine = try await makeRepository().groups(in: .mine, cursor: nil, near: nil)

        #expect(mine.items.map(\.name) == ["Kreuzberg Kickers", "Marta", "Tuesday Table Tennis", "Sunset 5-a-side",
                                           "Tempelhof Runners", "Sunday Padel Crew", "Friday padel", "Tempelhof Sevens",
                                           "Easy 8k loop", "Sunrise yoga", "Kickers Cup"])
        #expect(mine.items.map(\.role) == [.member, .member, .member, .member, .admin, .owner, .member, .member, .member,
                                           .member, .owner])
        #expect(mine.items.map(\.hasUnread) == [true, true] + Array(repeating: false, count: 9))
        #expect(mine.items.count(where: \.isDirect) == 1 && mine.items[1].isDirect)
        #expect(mine.items.count(where: \.isGroupChat) == 1 && mine.items[6].isGroupChat)
        #expect(mine.items.map(\.isTournamentRoom)
                == [false, false, true, false, false, false, false, true, false, false, true])
        #expect(mine.items.map(\.isEventRoom)
                == [false, false, false, true, false, false, false, false, true, true, false])
        #expect(mine.nextCursor == nil)
    }

    /// The fixture conversation is shaped like the backend's: kind `direct`, Marta as the counterpart and the name,
    /// private and full at two, no powers, `member`, unread, its roster the two of them. Starting a conversation with
    /// her answers it; with anyone else a new one is created under their id.
    @Test func theMartaConversationIsAFixtureThatStartDirectReplays() async throws {
        let repository = makeRepository()
        let marta = MockGroupFixtures.conversationCounterpart

        let conversation = try await repository.group(id: MockGroupFixtures.martaConversationID)
        #expect(conversation.isDirect && conversation.counterpart == marta && conversation.name == "Marta")
        #expect(conversation.visibility == .private && conversation.memberCount == 2 && conversation.maxMembers == 2)
        #expect(!conversation.membersCanCreateEvents && !conversation.membersCanInvite && conversation.role == .member)
        #expect(conversation.hasUnread && conversation.lastMessageId == MockChatFixtures.newestMessageID(for: conversation.id))
        #expect(try await repository.members(id: conversation.id).map(\.displayName) == ["Marta", "You"])

        #expect(repository.startDirect(with: marta.userId, name: marta.displayName) == conversation)
        let jonas = MockGroupFixtures.memberID(for: "Jonas")
        let started = repository.startDirect(with: jonas, name: "Jonas")
        #expect(started.isDirect && started.counterpart?.userId == jonas && started.counterpart?.displayName == "Jonas")
        #expect(started.id == MockGroupFixtures.directConversationID(for: jonas) && started.id != conversation.id)
        #expect(try await repository.groups(in: .mine, cursor: nil, near: nil).items.count(where: \.isDirect) == 2)
    }

    /// A cleared conversation is out of Mine but still readable; a new line or a replayed start brings it back, and a
    /// community cannot be hidden.
    @Test func aHiddenConversationLeavesMineUntilTheCounterpartWrites() async throws {
        let repository = makeRepository()
        let marta = MockGroupFixtures.martaConversationID

        repository.hideConversation(id: marta)

        let mine = try await repository.groups(in: .mine, cursor: nil, near: nil).items
        #expect(mine.map(\.name) == ["Kreuzberg Kickers", "Tuesday Table Tennis", "Sunset 5-a-side", "Tempelhof Runners",
                                     "Sunday Padel Crew", "Friday padel", "Tempelhof Sevens", "Easy 8k loop", "Sunrise yoga",
                                     "Kickers Cup"])
        #expect(try await repository.group(id: marta).isDirect, "the room stays readable while it is cleared")

        repository.unhideConversation(id: marta)
        #expect(try await repository.groups(in: .mine, cursor: nil, near: nil).items.contains { $0.id == marta })
        repository.hideConversation(id: marta)
        _ = repository.startDirect(with: MockGroupFixtures.conversationCounterpart.userId, name: "Marta")
        #expect(try await repository.groups(in: .mine, cursor: nil, near: nil).items.contains { $0.id == marta })

        repository.hideConversation(id: MockGroupFixtures.kickersID)
        let afterHidingAGroup = try await repository.groups(in: .mine, cursor: nil, near: nil).items
        #expect(afterHidingAGroup.count == 11, "only a conversation can be hidden")
    }

    @Test func discoverListsPublicGroupsNewestFirstAndSearchesByPrefix() async throws {
        let repository = makeRepository()

        let all = try await repository.groups(in: .discover(query: nil, type: nil), cursor: nil, near: nil).items
        #expect(all.map(\.name) == ["Spree Volley", "Tempelhof Runners", "Kreuzberg Kickers", "Berlin Basketball"])

        let searched = try await repository.groups(in: .discover(query: "ber", type: nil), cursor: nil, near: nil).items
        #expect(searched.map(\.name) == ["Berlin Basketball"])

        let typed = try await repository.groups(in: .discover(query: nil, type: .football), cursor: nil, near: nil).items
        #expect(typed.map(\.name) == ["Kreuzberg Kickers"])
    }

    /// Around a position the public groups come nearest first, like the backend's ranked page; every fixture community
    /// has a Berlin place, while the conversation and the rooms have none.
    @Test func discoverAroundAPositionComesNearestFirstAndEveryCommunityHasAPlace() async throws {
        let repository = makeRepository()

        let center = AppConfig.Location.mockCenter
        let near = try await repository.groups(in: .discover(query: nil, type: nil), cursor: nil, near: center)
        #expect(near.items.map(\.name) == ["Spree Volley", "Berlin Basketball", "Kreuzberg Kickers", "Tempelhof Runners"])
        let distances = near.items.compactMap { $0.distance(from: center)?.value }
        #expect(distances == distances.sorted() && distances.count == 4)

        let far = Coordinate.aroundMockCenter(lat: 5, lon: 5)
        let searched = try await repository.groups(in: .discover(query: "ber", type: nil), cursor: nil, near: far)
        #expect(searched.items.map(\.name) == ["Berlin Basketball"], "a search ignores the position")

        let all = try await repository.groups(in: .mine, cursor: nil, near: nil).items
        #expect(all.filter(\.isCommunity).allSatisfy { $0.location != nil })
        #expect(all.filter { !$0.isCommunity }.allSatisfy { $0.location == nil })
    }

    /// A private group is not there for an outsider, on reads and writes alike.
    @Test func privateGroupsAnswerNotFoundToOutsiders() async throws {
        let repository = makeRepository()

        await #expect(throws: AppError.groupNotFound) { try await repository.group(id: MockGroupFixtures.climbingID) }
        await #expect(throws: AppError.groupNotFound) { try await repository.join(id: MockGroupFixtures.climbingID) }
        #expect(try await repository.group(id: MockGroupFixtures.padelID).role == .owner, "the owner reads their private group")
    }

    @Test func joinAddsTheCallerOnceAndRefusesAFullGroup() async throws {
        let repository = makeRepository()

        let joined = try await repository.join(id: MockGroupFixtures.basketballID)
        #expect(joined.role == .member && joined.memberCount == 59)
        #expect(try await repository.join(id: MockGroupFixtures.basketballID).memberCount == 59, "a replay changes nothing")
        #expect(try await repository.groups(in: .mine, cursor: nil, near: nil).items.count == 12)
        let joinLines = logger.messages(in: .groups, at: .info)
        #expect(joinLines.contains { $0.contains(joined.id) } && !joinLines.contains { $0.contains(joined.name) })

        await #expect(throws: AppError.groupFull) { try await repository.join(id: MockGroupFixtures.volleyID) }
    }

    @Test func leaveRefusesTheOwnerAndBumpsTheEpochForEveryoneElse() async throws {
        let repository = makeRepository()

        let left = try await repository.leave(id: MockGroupFixtures.kickersID)
        #expect(!left.isMember && left.memberCount == 33 && left.channelEpoch == 2)
        await #expect(throws: AppError.notAMember) { try await repository.leave(id: MockGroupFixtures.kickersID) }
        await #expect(throws: AppError.ownerCannotLeave) { try await repository.leave(id: MockGroupFixtures.padelID) }
    }

    @Test func createReplaysTheSameIdAndTheOwnerCanEditAndDelete() async throws {
        let repository = makeRepository()
        let draft = GroupDraft.fixture()

        let created = try await repository.create(draft)
        #expect(created.id == draft.clientId && created.role == .owner && created.memberCount == 1)
        #expect(try await repository.create(draft) == created)
        let createLines = logger.messages(in: .groups, at: .info)
        #expect(createLines.contains { $0.contains(draft.clientId) } && !createLines.contains { $0.contains(draft.name) })

        var edited = draft
        edited.name = "Renamed"
        #expect(try await repository.update(id: created.id, edited).name == "Renamed")
        #expect(try await repository.delete(id: created.id).isDeleted)
        await #expect(throws: AppError.groupNotFound) { try await repository.group(id: created.id) }
    }

    /// Like Laurel: the same id with other details is `GROUP_ID_REUSED`; an update makes the new details the stored ones.
    @Test func aRepeatedCreateWithOtherDetailsIsIdReused() async throws {
        let repository = makeRepository()
        let draft = GroupDraft.fixture()
        let created = try await repository.create(draft)
        var edited = draft
        edited.name = "Renamed"

        await #expect(throws: AppError.createIdReused) { try await repository.create(edited) }
        #expect(try await repository.group(id: created.id).name == created.name, "nothing changed")

        let updated = try await repository.update(id: created.id, edited)
        #expect(try await repository.create(edited) == updated)
        await #expect(throws: AppError.createIdReused) { try await repository.create(draft) }
    }

    @Test func rolesGateEditingAndDeleting() async {
        let repository = makeRepository()

        await #expect(throws: AppError.insufficientRole) {
            try await repository.update(id: MockGroupFixtures.kickersID, .fixture())
        }
        await #expect(throws: AppError.insufficientRole) { try await repository.delete(id: MockGroupFixtures.runnersID) }
        await #expect(throws: AppError.insufficientRole) { try await repository.bans(id: MockGroupFixtures.kickersID) }
    }

    /// The roster: owner first, then admins, then by join time, with the caller's own row in their role.
    @Test func membersListTheRosterWithTheCaller() async throws {
        let repository = makeRepository()

        let kickers = try await repository.members(id: MockGroupFixtures.kickersID)
        #expect(kickers.map(\.role) == [.owner, .admin, .member, .member, .member])
        #expect(kickers.last?.userId == TestFixtures.user.id && kickers.last?.displayName == "You")

        let padel = try await repository.members(id: MockGroupFixtures.padelID)
        #expect(padel.first?.userId == TestFixtures.user.id && padel.first?.role == .owner)
        #expect(!padel.contains { $0.role == .banned })
        #expect(try await repository.bans(id: MockGroupFixtures.padelID).map(\.displayName) == ["Priya"])

        await #expect(throws: AppError.groupNotFound) { try await repository.members(id: MockGroupFixtures.climbingID) }
    }

    /// A public group's roster answers any signed-in caller, without a row for someone who is not in; a guest gets the
    /// backend's 401; a private group stays out of reach.
    @Test func publicRostersAnswerOutsidersWithoutACallerRow() async throws {
        let repository = makeRepository()

        let basketball = try await repository.members(id: MockGroupFixtures.basketballID)
        #expect(basketball.map(\.displayName) == ["Dev", "Marta"])
        #expect(!basketball.contains { $0.userId == TestFixtures.user.id })

        identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired) { try await repository.members(id: MockGroupFixtures.basketballID) }
    }

    /// The marker is monotonic like the backend's, and Mine reflects it: a room read here is read on the next load.
    @Test func markReadMovesTheMarkerForwardOnlyAndClearsTheUnreadFlag() async throws {
        let repository = makeRepository()
        let kickers = MockGroupFixtures.kickersID
        let newest = MockChatFixtures.newestMessageID(for: kickers)
        let older = MockChatFixtures.lastReadMessageID(for: kickers)

        #expect(try repository.markRead(id: kickers, messageID: newest) == newest)
        #expect(try await repository.group(id: kickers).hasUnread == false)
        #expect(try await repository.groups(in: .mine, cursor: nil, near: nil).items.filter(\.hasUnread).map(\.id)
                == [MockGroupFixtures.martaConversationID], "only the conversation's unread lines are left")

        #expect(try repository.markRead(id: kickers, messageID: older) == newest)
        #expect(try await repository.group(id: kickers).membership?.lastReadMessageId == newest)
        #expect(throws: AppError.notAMember) { try repository.markRead(id: MockGroupFixtures.basketballID, messageID: newest) }
    }

    /// What a mock event hosted in one of these groups carries as its badge.
    @Test func refNamesTheGroupAndIsNilForAnUnknownId() throws {
        let kickers = try #require(MockGroupFixtures.ref(for: MockGroupFixtures.kickersID))
        let padel = try #require(MockGroupFixtures.ref(for: MockGroupFixtures.padelID))

        let expected = EventGroupRef(id: MockGroupFixtures.kickersID,
                                     name: "Kreuzberg Kickers",
                                     visibility: .public,
                                     isDeleted: false)
        #expect(kickers == expected)
        #expect(padel.visibility == .private && !padel.isLinkable)
        #expect(MockGroupFixtures.make(now: .now).map(\.ref).contains(kickers))
        #expect(MockGroupFixtures.ref(for: "nowhere") == nil)
    }

    @Test func adminsRemoveAndBanMembersOwnersPromote() async throws {
        let repository = makeRepository()
        let sam = MockGroupFixtures.memberID(for: "Sam")
        let aiko = MockGroupFixtures.memberID(for: "Aiko")
        let tom = MockGroupFixtures.memberID(for: "Tom")

        let afterRemoval = try await repository.remove(id: MockGroupFixtures.runnersID, userID: sam)
        #expect(afterRemoval.memberCount == 11 && afterRemoval.channelEpoch == 2 && afterRemoval.role == .admin)
        await #expect(throws: AppError.insufficientRole) {
            try await repository.remove(id: MockGroupFixtures.runnersID, userID: aiko)
        }

        let noor = MockGroupFixtures.memberID(for: "Noor")
        let banned = try await repository.setRole(id: MockGroupFixtures.runnersID, userID: noor, .banned)
        #expect(banned.role == .banned)
        #expect(try await repository.bans(id: MockGroupFixtures.runnersID).map(\.userId) == [banned.userId])
        try await repository.unban(id: MockGroupFixtures.runnersID, userID: banned.userId)
        #expect(try await repository.bans(id: MockGroupFixtures.runnersID).isEmpty)

        await #expect(throws: AppError.insufficientRole) {
            try await repository.setRole(id: MockGroupFixtures.runnersID, userID: aiko, .admin)
        }
        #expect(try await repository.setRole(id: MockGroupFixtures.padelID, userID: tom, .member).role == .member)
    }
}
