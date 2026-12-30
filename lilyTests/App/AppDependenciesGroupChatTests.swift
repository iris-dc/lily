import Foundation
import SwiftUI
import Testing
@testable import lily

/// The group chat wiring per launch argument, and one walk through the mocks the way the screens drive them.
@MainActor
struct AppDependenciesGroupChatTests {
    @Test func mockEventsSelectTheMockRepositoryAndTheDefaultTheRemoteOne() {
        let mocked = AppDependencies.makeDefault(arguments: [AppConfig.LaunchArguments.mockEvents], defaults: makeTestDefaults())
        #expect(mocked.groupChatRepository is MockGroupChatRepository)
        #expect(makePreviewDependencies().groupChatRepository is MockGroupChatRepository)

        let remote = AppDependencies.makeDefault(arguments: [], defaults: makeTestDefaults())
        #expect(remote.groupChatRepository is RemoteGroupChatRepository)
    }

    /// The compose sheet creates over the group mock, so the chat is in Mine (never among the communities) with its
    /// people on the roster; its info screen adds, renames and deletes it, and deleting ends the room everywhere.
    @Test func aChatMadeInTheMockLivesInMineUntilItsOwnerDeletesIt() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myGroups.reload()
        let opened = Recorded<SportGroup>()
        let compose = dependencies.makeNewGroupChatViewModel(onCreated: opened.record)

        await compose.prepare()
        compose.name = "Sunday five"
        let people = compose.picker.candidates.filter { ["Marta", "Jonas"].contains($0.displayName) }
        people.forEach(compose.picker.toggle)
        await compose.submit()

        let chat = try #require(compose.createdChat)
        #expect(opened.values == [chat] && chat.isGroupChat && chat.memberCount == 3 && chat.role == .owner)
        #expect(dependencies.myGroups.groups.first == chat && !dependencies.myGroups.communities.contains(chat))

        let info = dependencies.makeGroupChatInfoViewModel(for: chat, context: .fromChat)
        let add = dependencies.makeAddGroupChatPeopleViewModel(for: chat, onChange: info.accept)
        await add.prepare()
        #expect(!add.picker.candidates.contains { $0.displayName == "Marta" }, "members are not offered again")
        add.picker.toggle(try #require(add.picker.candidates.first { $0.displayName == "Aiko" }))
        await add.submit()
        #expect(info.chat.memberCount == 4)

        let rename = dependencies.makeRenameGroupChatViewModel(for: info.chat, onChange: info.accept)
        rename.name = "Sunday six"
        await rename.submit()
        #expect(info.chat.name == "Sunday six")
        #expect(dependencies.myGroups.groups.first { $0.id == chat.id }?.name == "Sunday six")

        await info.delete()
        #expect(info.hasEnded && !dependencies.myGroups.groups.contains { $0.id == chat.id })
        await dependencies.myGroups.reload()
        #expect(!dependencies.myGroups.groups.contains { $0.id == chat.id }, "the group mock deleted it")
    }

    /// The fixture chat is the member's side: its info screen offers a leave, and leaving takes it out of Mine.
    @Test func leavingTheFixtureChatTakesItOutOfMine() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myGroups.reload()
        let friday = try #require(dependencies.myGroups.groups.first { $0.id == MockGroupChatFixtures.fridayPadelID })
        let info = dependencies.makeGroupChatInfoViewModel(for: friday, context: .fromChat)
        #expect(info.canLeave && !info.canRename && info.canAddPeople)

        await info.leave()

        #expect(info.hasEnded && !dependencies.myGroups.groups.contains { $0.id == friday.id })
    }
}

/// The invite link wiring: the launch argument a UI test opens the app with, and one walk from a link to the chat.
@MainActor
struct AppDependenciesInviteLinkTests {
    private let flags = AppConfig.LaunchArguments.self
    private let runnersLink = "https://iskra.red/join#\(MockGroupChatFixtures.morningRunnersToken)"

    /// The mock root launched with `extra`, once the session check has answered and a link handed over with
    /// the launch has been routed.
    private func launched(_ extra: [String] = []) async -> AppDependencies {
        let dependencies = makeMockDependencies(extraArguments: extra)
        await dependencies.sessionController.restore()
        await drain()
        return dependencies
    }

    /// The same for a launch whose caller then signs in.
    private func launchedSignedIn(with link: String) async -> AppDependencies {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [flags.openURL, link])
        await settle(until: { dependencies.inviteLinks.pending != nil })
        return dependencies
    }

    /// `-open-url` hands the link over as a universal link would, and it is kept once the session check has
    /// answered; anything that is no invite link is ignored.
    @Test func openURLKeepsAnInviteLinkAndIgnoresAnythingElse() async {
        let opened = makeMockDependencies(extraArguments: [flags.openURL, runnersLink])
        #expect(opened.inviteLinks.pending == nil, "the link waits for the session check")
        await settle(until: { opened.inviteLinks.pending != nil })
        #expect(opened.inviteLinks.pending?.link.token == MockGroupChatFixtures.morningRunnersToken)
        #expect(opened.inviteLinks.needsSignIn(in: opened.sessionController.state), "the launch starts signed out")

        #expect(await launched().inviteLinks.pending == nil)
        #expect(await launched([flags.openURL]).inviteLinks.pending == nil)
        #expect(await launched([flags.openURL, "not a link"]).inviteLinks.pending == nil)
        #expect(await launched([flags.openURL, "https://example.com/join#x"]).inviteLinks.pending == nil)
    }

    /// The link survives the sign-in it waits behind, and a sign-out drops it with the rest of the session.
    @Test func theLinkWaitsThroughASignInAndGoesWithTheSession() async {
        let dependencies = await launched([flags.openURL, runnersLink])

        await dependencies.sessionController.signIn(with: .apple)
        let state = dependencies.sessionController.state
        #expect(dependencies.inviteLinks.joinable(in: state) != nil && !dependencies.inviteLinks.needsSignIn(in: state))

        await dependencies.sessionController.signOut()
        #expect(dependencies.inviteLinks.pending == nil)
    }

    /// The join sheet over the mocks: the fixture chat the caller is not in enters Mine and opens on Chats.
    @Test func aLinkToTheFixtureChatJoinsItAndOpensIt() async throws {
        let dependencies = await launchedSignedIn(with: runnersLink)
        await dependencies.myGroups.reload()
        let before = dependencies.myGroups.groups.count
        let pending = try #require(dependencies.inviteLinks.joinable(in: dependencies.sessionController.state))
        let join = dependencies.makeJoinGroupChatViewModel(for: pending.link) { dependencies.navigation.open(chat: $0) }

        await join.load()
        #expect(join.state == .ready(.fixture(chatId: MockGroupChatFixtures.morningRunnersID, name: "Morning runners")))
        #expect(dependencies.myGroups.groups.count == before, "nothing joins without the tap")
        await join.join()

        let chat = try #require(join.joinedChat)
        #expect(chat.id == MockGroupChatFixtures.morningRunnersID && chat.role == .member && chat.memberCount == 4)
        #expect(dependencies.myGroups.groups.count == before + 1 && dependencies.myGroups.groups.contains(chat))
        #expect(dependencies.navigation.selectedTab == .chat && dependencies.navigation.chatPath.count == 1)
        await dependencies.myGroups.reload()
        #expect(dependencies.myGroups.groups.contains { $0.id == chat.id }, "the group mock holds the membership")
    }

    /// Another link while the join sheet is up is a new presentation for that link: the root keys the sheet's
    /// content on the pending id, so the view model is built again and the chat shown is the second link's.
    @Test func aSecondLinkIsPreviewedInPlaceOfTheFirst() async throws {
        let dependencies = await launchedSignedIn(with: runnersLink)
        let state = dependencies.sessionController.state
        let first = try #require(dependencies.inviteLinks.joinable(in: state))
        let firstSheet = dependencies.makeJoinGroupChatViewModel(for: first.link) { _ in }
        await firstSheet.load()
        #expect(firstSheet.state == .ready(.fixture(chatId: MockGroupChatFixtures.morningRunnersID, name: "Morning runners")))

        let fridayLink = try #require(GroupChatInviteLink.url(carrying: MockGroupChatFixtures.fridayPadelToken))
        dependencies.inviteLinks.receive(fridayLink)
        let second = try #require(dependencies.inviteLinks.joinable(in: state))
        let secondSheet = dependencies.makeJoinGroupChatViewModel(for: second.link) { _ in }
        await secondSheet.load()

        #expect(second.id != first.id && second.link != first.link, "what the sheet's content is keyed on moved")
        let shown = GroupChatInvitePreview.fixture(chatId: MockGroupChatFixtures.fridayPadelID, memberCount: 4, isMember: true)
        #expect(secondSheet.state == .ready(shown), "the second link's chat, not the first's")
    }

    /// Someone already in the link's chat is handed it from Mine: no join is sent, so the chat's count stays.
    @Test func aLinkToAChatTheCallerIsInOpensItFromMine() async throws {
        let friday = "https://iskra.red/join#\(MockGroupChatFixtures.fridayPadelToken)"
        let dependencies = await launchedSignedIn(with: friday)
        await dependencies.myGroups.reload()
        let before = dependencies.myGroups.groups
        let pending = try #require(dependencies.inviteLinks.joinable(in: dependencies.sessionController.state))
        let join = dependencies.makeJoinGroupChatViewModel(for: pending.link) { dependencies.navigation.open(chat: $0) }

        await join.load()
        await join.join()

        #expect(join.joinedChat?.id == MockGroupChatFixtures.fridayPadelID && dependencies.myGroups.groups == before)
        #expect(dependencies.navigation.selectedTab == .chat && dependencies.navigation.chatPath.count == 1)
    }

    /// The link sheet over the mocks: the owner's chat gets a link, and the reset replaces it.
    @Test func theOwnersLinkSheetReadsAndResetsTheLink() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let people = [MockGroupFixtures.memberID(for: "Marta"), MockGroupFixtures.memberID(for: "Jonas")]
        let chat = try await dependencies.groupChatRepository.create(GroupChatDraft(name: "Sunday five", memberIDs: people))
        let sheet = dependencies.makeGroupChatInviteLinkViewModel(for: chat)

        await sheet.load()
        let first = try #require(sheet.link)
        #expect(sheet.canReset && GroupChatInviteLink(url: first) != nil, "the link is one the app opens")
        await sheet.reset()

        #expect(sheet.link != first && sheet.link.flatMap(GroupChatInviteLink.init(url:)) != nil)
        let reopened = dependencies.makeGroupChatInviteLinkViewModel(for: chat)
        #expect(reopened.link == sheet.link, "the sheet that opens again shows the link the session holds")
        await dependencies.sessionController.signOut()
        #expect(dependencies.makeGroupChatInviteLinkViewModel(for: chat).link == nil, "and none after the session")
        let friday = MockGroupChatFixtures.fridayPadel(now: .now)
        #expect(!dependencies.makeGroupChatInviteLinkViewModel(for: friday).canReset, "a member reads it and resets nothing")
    }
}
