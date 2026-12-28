import Foundation
import SwiftUI
import Testing
@testable import lily

/// The people wiring per launch argument; the main suite is at its type-body limit.
@MainActor
struct AppDependenciesPeopleTests {
    @Test func mockEventsSelectTheMockUserRepositoryAndTheDefaultTheRemoteOne() {
        let mocked = AppDependencies.makeDefault(arguments: [AppConfig.LaunchArguments.mockEvents], defaults: makeTestDefaults())
        #expect(mocked.userRepository is MockUserRepository)
        #expect(makePreviewDependencies().userRepository is MockUserRepository)

        let remote = AppDependencies.makeDefault(arguments: [], defaults: makeTestDefaults())
        #expect(remote.userRepository is RemoteUserRepository)
    }

    /// The user mock reads the group mock's rosters, so a profile names the people the other mocks name and a
    /// conversation started here is in Mine on the next load; the shared history comes from the event and tournament
    /// mocks (Marta hosts Sunset 5-a-side, which the caller joined, and organises the table tennis the caller plays).
    @Test func theMockProfilesFollowTheMockRostersAndConversationsReachMine() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let marta = UserProfileDestination(userId: MockGroupFixtures.memberID(for: "Marta"), displayName: "Marta")
        let viewModel = dependencies.makeUserProfileViewModel(for: marta)

        await viewModel.load()
        let profile = try #require(viewModel.profile)
        #expect(profile.sharedGroups.map(\.name) == ["Kreuzberg Kickers"])
        #expect(profile.bio == MockUserFixtures.bio(of: marta.userId) && profile.bio?.isEmpty == false)
        #expect(profile.sharedEvents.map(\.title).contains("Sunset 5-a-side"))
        #expect(profile.sharedEvents.map(\.startsAt) == profile.sharedEvents.map(\.startsAt).sorted(by: >), "latest first")
        #expect(profile.sharedTournaments.map(\.id).contains("mock-tournament-table-tennis"))
        #expect(profile.sharedTournaments.allSatisfy { $0.status != .cancelled })
        #expect(viewModel.canMessage && !viewModel.isSelf)

        // The mock world's reports know its people: Marta wears a photo that can be reported, the caller's own cannot.
        #expect(profile.avatar != nil && viewModel.canReportPhoto)
        _ = try await dependencies.moderationRepository.report(ReportPayload(target: viewModel.photoReportTarget, reason: .spam))
        let own = try #require(dependencies.identity.currentUserID)
        await #expect(throws: AppError.reportFailed) {
            try await dependencies.moderationRepository.report(ReportPayload(target: .avatar(of: own), reason: .spam))
        }

        await viewModel.message()
        let conversation = try #require(dependencies.myGroups.groups.first { $0.isDirect })
        #expect(conversation.name == "Marta" && viewModel.openedConversation == conversation)
        #expect(dependencies.navigation.chatPath.isEmpty, "the chat is pushed in place, not on the Chats tab")
        await dependencies.myGroups.reload()
        #expect(dependencies.myGroups.groups.contains(conversation), "the group mock remembers the conversation")
        #expect(!dependencies.myGroups.communities.contains(conversation), "Home never lists a conversation")
    }

    /// A block made anywhere takes the conversation with that person off Chats: the backend's Mine no longer
    /// lists it, the mock's neither, and the store asks again by itself.
    @Test func aBlockTakesTheConversationOffChats() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let marta = UserProfileDestination(userId: MockGroupFixtures.memberID(for: "Marta"), displayName: "Marta")
        let viewModel = dependencies.makeUserProfileViewModel(for: marta)
        await viewModel.message()
        let conversation = try #require(viewModel.openedConversation)
        #expect(dependencies.myGroups.groups.contains(conversation))

        try await dependencies.blocks.block(userID: marta.userId)
        await settle(until: { !dependencies.myGroups.groups.contains { $0.id == conversation.id } })

        #expect(!dependencies.myGroups.groups.contains { $0.id == conversation.id })
        #expect(!viewModel.canMessage, "and the profile offers no way back into it")
    }

    /// The caller's own profile lists their own rooms and games and carries the bio the profile mock holds.
    @Test func theMockOwnProfileCarriesTheWrittenBioAndOwnHistory() async throws {
        let dependencies = await makeSignedInMockDependencies()
        _ = try await dependencies.profile.updateBio(to: "Football, mostly.")
        let me = UserProfileDestination(userId: try #require(dependencies.identity.currentUserID), displayName: "You")
        let viewModel = dependencies.makeUserProfileViewModel(for: me)

        await viewModel.load()

        let profile = try #require(viewModel.profile)
        #expect(viewModel.isSelf && profile.bio == "Football, mostly.")
        #expect(!profile.sharedEvents.isEmpty && !profile.sharedTournaments.isEmpty && !profile.sharedGroups.isEmpty)
    }

    /// One block list behind the profile's menu and an invite card's: a block made on Noor's profile takes her
    /// invites off the inbox at once, and the mock inbox, like the backend's, leaves them out of the next page.
    @Test func aBlockMadeOnAProfileTakesThatPersonsInvitesOffTheInbox() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let noor = MockGroupFixtures.memberID(for: MockInboxFixtures.inviterName)
        await dependencies.inbox.reload()
        #expect(dependencies.inbox.items.contains { $0.inviteSender?.id == noor })
        let inbox = dependencies.makeInboxViewModel()
        let sender = try #require(dependencies.inbox.items.compactMap(\.inviteSender).first { $0.id == noor })
        #expect(inbox.canModerate(sender) && inbox.canBlock(sender), "the card's menu is wired")
        let profile = dependencies.makeUserProfileViewModel(for: UserProfileDestination(userId: noor, displayName: "Noor"))
        #expect(profile.canReport && profile.canBlock)

        await profile.block()

        #expect(dependencies.blocks.blockedUserIDs == [noor] && !profile.canBlock && !inbox.canBlock(sender))
        #expect(!dependencies.inbox.items.contains { $0.inviteSender?.id == noor }, "dropped without a reload")
        await dependencies.inbox.reload()
        #expect(!dependencies.inbox.items.isEmpty && !dependencies.inbox.items.contains { $0.inviteSender?.id == noor })
        _ = try await dependencies.moderationRepository.report(ReportPayload(target: profile.reportTarget, reason: .harassment))
    }
}
