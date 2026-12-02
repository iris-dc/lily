import Foundation
import Testing
@testable import lily

/// The group chat wiring per launch argument, and one walk through the mocks the way the screens drive them.
@MainActor
struct AppDependenciesGroupChatTests {
    @Test func mockEventsSelectTheMockRepositoryAndTheDefaultTheRemoteOne() {
        let mocked = AppDependencies.makeDefault(arguments: [AppConfig.LaunchArguments.mockEvents], defaults: makeTestDefaults())
        #expect(mocked.groupChatRepository is MockGroupChatRepository)
        #expect(AppDependencies.makeMock().groupChatRepository is MockGroupChatRepository)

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
