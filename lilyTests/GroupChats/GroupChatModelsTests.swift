import Foundation
import Testing
@testable import lily

struct GroupChatModelsTests {
    private let userID = "u-1"

    @Test func theKindTravelsAsGroupChatAndRoundTrips() throws {
        #expect(GroupKind.groupChat.wireName == "group_chat" && GroupKind(wireName: "group_chat") == .groupChat)
        let chat = SportGroup.groupChatFixture(role: .owner)
        let decoded = try APIJSONCoding.makeDecoder().decode(SportGroup.self, from: APIJSONCoding.makeEncoder().encode(chat))
        #expect(decoded == chat && decoded.isGroupChat && !decoded.isCommunity && !decoded.isDirect)
    }

    /// The backend's answer to a create: a private chat of 50 at most, the caller its owner.
    @Test func theContractChatDecodes() throws {
        let chat = try ContractSamples.decode(SportGroup.self, from: ContractSamples.groupChat)

        #expect(chat.isGroupChat && chat.name == "Friday padel" && chat.visibility == .private)
        #expect(chat.memberCount == 3 && chat.maxMembers == AppConfig.GroupChats.memberRange.upperBound)
        #expect(chat.role == .owner && !chat.membersCanCreateEvents && chat.membersCanInvite)
        #expect(chat.counterpart == nil && chat.location == nil && chat.type == nil)
        let people = try ContractSamples.decode(Page<InviteCandidate>.self, from: ContractSamples.groupChatCandidates)
        #expect(people.items.map(\.displayName) == ["Noor", "Tom"] && people.items.map(\.via) == [.group, .event])
        #expect(people.items.allSatisfy { !$0.isInvited })
    }

    @Test func theCaptionNamesTheKindAndTheSizeAndTheMarkIsTheBubbles() {
        let chat = SportGroup.groupChatFixture(memberCount: 6)

        #expect(chat.caption() == "Group chat · 6 members")
        #expect(chat.caption(suffix: "Active today") == "Group chat · 6 members · Active today")
        #expect(chat.avatarSymbol == DesignTokens.Symbols.groupChat)
        #expect(chat.renamed(to: "Padel").name == "Padel" && chat.renamed(to: "Padel").memberCount == 6)
    }

    /// The owner renames, removes and deletes and cannot leave; a member leaves; both add people, poll and chat; nobody
    /// invites, bans, changes a role or hosts a game.
    @Test(arguments: [MemberRole.owner, .member])
    func aChatKeepsTheOwnerAndMemberRungsWithItsOwnPowers(role: MemberRole) {
        let chat = SportGroup.groupChatFixture(role: role)
        let access = GroupAccess(group: chat, userID: userID)
        let isOwner = role == .owner

        #expect(access == .groupChat(role))
        #expect(access.isMember && access.canChat && access.canSeeMembers(in: chat) && access.canAddPeople)
        #expect(access.canCreatePolls(in: chat) && access.canPin(in: chat) == isOwner)
        #expect(access.canEdit == isOwner && access.canDelete == isOwner && access.canLeave == !isOwner)
        #expect(access.canRemove(.member) == isOwner && !access.canRemove(.owner))
        #expect(!access.canBan(.member) && !access.canChangeRoles)
        #expect(!access.canInvite(in: chat) && !access.canCreateEvents(in: chat))
        #expect(access.canReport(in: chat) == !isOwner)
    }

    /// Someone who is not in it sees a private group like any other; a guest sees a guest's.
    @Test func anOutsiderOfAChatGetsNoneOfIt() {
        let chat = SportGroup.groupChatFixture(role: nil)

        #expect(GroupAccess(group: chat, userID: userID) == .inviteOnly)
        #expect(GroupAccess(group: chat, userID: nil) == .guest)
        #expect(!GroupAccess(group: chat, userID: userID).canAddPeople)
        #expect(!GroupAccess(group: .fixture(role: .owner), userID: userID).canAddPeople, "a group invites instead")
    }

    @Test func aDraftNeedsANameAndTwoToFortyNinePeople() {
        let people = (2...60).map { "u-\($0)" }
        #expect(GroupChatDraft.fixture().isValid)
        #expect(GroupChatDraft.fixture(name: "  ab ").issues == [.nameTooShort])
        #expect(GroupChatDraft.fixture(name: String(repeating: "a", count: 61)).issues == [.nameTooLong])
        #expect(GroupChatDraft.fixture(name: String(repeating: "a", count: 60)).isValid)
        #expect(GroupChatDraft.fixture(memberIDs: ["u-2"]).issues == [.tooFewPeople])
        #expect(GroupChatDraft.fixture(memberIDs: Array(people.prefix(49))).isValid)
        #expect(GroupChatDraft.fixture(memberIDs: Array(people.prefix(50))).issues == [.tooManyPeople])
        #expect(GroupChatDraft().issues == [.nameTooShort, .tooFewPeople])
        #expect(AppConfig.GroupChats.memberRange == 3...50 && AppConfig.GroupChats.pickedRange == 2...49)
    }

    @Test func aNewDraftCarriesALowerCaseClientId() {
        let draft = GroupChatDraft()
        #expect(draft.clientId == draft.clientId.lowercased() && UUID(uuidString: draft.clientId) != nil)
        #expect(GroupChatDraft().clientId != draft.clientId)
    }

    @Test func theCreatePayloadCarriesTheIdTheTrimmedNameAndThePeople() throws {
        let payload = CreateGroupChatPayload(draft: .fixture(name: " Friday padel "))
        let json = try ContractSamples.jsonObject(of: payload)

        #expect(json["clientChatId"] as? String == "3f2504e0-4f89-11d3-9a0c-0305e82c3301")
        #expect(json["name"] as? String == "Friday padel" && json["memberIds"] as? [String] == ["u-2", "u-3"])
        #expect(json.count == 3)
    }

    @Test func everyDraftIssueHasAHint() {
        for issue in GroupChatDraft.Issue.allCases {
            #expect(!AppBranding.GroupChats.hint(for: issue).isEmpty)
        }
        #expect(AppBranding.GroupChats.hint(for: .tooFewPeople) == "Pick at least 2 people")
        #expect(AppBranding.GroupChats.hint(for: .nameTooShort) == "Give the chat a name of at least 3 characters")
    }
}
