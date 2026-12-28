import Foundation
import SwiftUI
import Testing
@testable import lily

@MainActor
struct UserProfileViewModelTests {
    private let harness = GroupHarness()
    private let users = FakeUserRepository()

    private func makeViewModel(destination: UserProfileDestination = .fixture()) -> UserProfileViewModel {
        UserProfileViewModel(destination: destination,
                             repository: users,
                             identity: harness.identity,
                             conversations: ConversationStarter(repository: users,
                                                                myGroups: harness.store,
                                                                places: harness.places,
                                                                errorCenter: harness.errorCenter,
                                                                logger: harness.logger,
                                                                tryAgainDelay: .zero),
                             errorCenter: harness.errorCenter,
                             logger: harness.logger)
    }

    @Test func loadShowsTheProfileAndLogsTheOpenOnce() async {
        let viewModel = makeViewModel()
        #expect(viewModel.state == .loading && viewModel.displayName == "Marta", "the row's name shows until the profile answers")

        await viewModel.load()
        await viewModel.load()

        #expect(viewModel.state == .loaded(.fixture()))
        #expect(viewModel.profile?.sharedGroups.map(\.name) == ["Kreuzberg Kickers"])
        #expect(users.requestedProfileIDs == ["u-2", "u-2"])
        #expect(harness.logs(.info).mentioning("u-2", "opened").count == 1)
    }

    /// The profile's current name replaces the one the row carried.
    @Test func theProfilesNameWinsOnceLoaded() async {
        users.profileResult = .success(.fixture(displayName: "Marta K."))
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.displayName == "Marta K.")
    }

    /// A row listed before its person deleted their account: the profile says the account is gone, with no popup,
    /// nothing to retry and no message to send; a refusal the screen shows is a warning, never an error line.
    @Test func aDeletedPersonsProfileIsGone() async {
        users.profileResult = .failure(.userNotFound)
        let viewModel = makeViewModel()
        #expect(viewModel.canMessage)

        await viewModel.load()

        #expect(viewModel.state == .gone && viewModel.phase == .gone && !viewModel.canMessage)
        #expect(harness.presentedError == nil)
        #expect(harness.logs(.warning).mentioning("Profile u-2 is no longer there").count == 1 && harness.logs(.error).isEmpty)
        await viewModel.message()
        #expect(users.conversationRequests.isEmpty)
    }

    /// An account deleted while its profile was on screen: the next reload says so too.
    @Test func aProfileThatGoesWhileShownIsGone() async {
        let viewModel = makeViewModel()
        await viewModel.load()
        users.profileResult = .failure(.userNotFound)

        await viewModel.load()

        #expect(viewModel.state == .gone && viewModel.profile == nil)
    }

    @Test func aFailedLoadReachesThePopupAndOffersARetry() async {
        users.profileResult = .failure(.profileUnavailable)
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.state == .failed)
        #expect(harness.presentedError == .profileUnavailable)
        #expect(harness.logs(.error).count == 1)
    }

    /// The screen fades on the phase, never on the profile: the first answer and a failure are new phases, a profile
    /// reloaded with other values is not, neither while its request is out nor once it answered, so the rows on
    /// screen keep their place.
    @Test func thePhaseFollowsTheStateWithoutTheProfile() async {
        let viewModel = makeViewModel()
        #expect(viewModel.phase == .waiting)

        await viewModel.load()
        #expect(viewModel.phase == .arrived)

        users.profileResult = .success(.fixture(displayName: "Marta K."))
        users.holdsRequests = true
        let reload = Task { await viewModel.load() }
        await settle(until: { users.requestedProfileIDs.count == 2 })
        #expect(viewModel.phase == .arrived, "a reload is no new phase while its request is out")
        users.releaseRequests()
        await reload.value
        #expect(viewModel.displayName == "Marta K." && viewModel.phase == .arrived, "nor once it answered")

        users.profileResult = .failure(.profileUnavailable)
        let failing = makeViewModel()
        await failing.load()
        #expect(failing.phase == .failed)
    }

    /// Unlike a reload over a loaded profile, a retry from the failed state has nothing to keep on screen, so the
    /// screen waits again until the profile answers.
    @Test func aRetryAfterAFailedProfileLoadWaitsThenShowsTheProfile() async {
        users.profileResult = .failure(.profileUnavailable)
        let viewModel = makeViewModel()
        await viewModel.load()
        #expect(viewModel.state == .failed)

        users.profileResult = .success(.fixture())
        users.holdsRequests = true
        let retry = Task { await viewModel.load() }
        await settle(until: { users.requestedProfileIDs.count == 2 })
        #expect(viewModel.state == .loading, "a retry waits afresh, not on the stale failure")

        users.releaseRequests()
        await retry.value

        #expect(viewModel.state == .loaded(.fixture()))
        #expect(users.requestedProfileIDs == ["u-2", "u-2"])
        #expect(harness.logs(.error).count == 1, "the first failure alone was logged")
        #expect(harness.presentedError == .profileUnavailable, "the first failure's popup; the retry raised none")
        #expect(harness.logs(.info).mentioning("u-2", "opened").count == 1)
    }

    @Test func selfHidesTheMessageButtonAndNeverStartsAConversation() async {
        let viewModel = makeViewModel(destination: .fixture(userId: TestFixtures.user.id, displayName: "Test Person"))

        #expect(viewModel.isSelf && !viewModel.canMessage)
        await viewModel.message()

        #expect(users.conversationRequests.isEmpty)
        #expect(viewModel.openedConversation == nil)
    }

    @Test func guestsCannotMessage() async {
        harness.identity.currentUserID = nil
        let viewModel = makeViewModel()

        #expect(!viewModel.canMessage && !viewModel.isSelf)
        await viewModel.message()

        #expect(users.conversationRequests.isEmpty)
    }

    /// From the conversation itself "Message" would push the same chat again, so the profile its info button opens
    /// offers none, as the group detail reached from a chat hides "Open chat".
    @Test func theProfileReachedFromTheConversationOffersNoMessage() async {
        let viewModel = makeViewModel(destination: .fixture(context: .fromChat))

        #expect(!viewModel.canMessage && !viewModel.isSelf)
        await viewModel.message()

        #expect(users.conversationRequests.isEmpty && viewModel.openedConversation == nil)
    }

    /// The view's task restarts on the way back from a pushed group: the profile on screen stays while the reload runs
    /// and when it fails, and the popup says why.
    @Test func aReloadKeepsTheLoadedProfile() async {
        let viewModel = makeViewModel()
        await viewModel.load()
        users.holdsRequests = true
        let reload = Task { await viewModel.load() }
        await settle(until: { users.requestedProfileIDs.count == 2 })
        #expect(viewModel.state == .loaded(.fixture()), "no wait over a profile already on screen")

        users.profileResult = .failure(.profileUnavailable)
        users.releaseRequests()
        await reload.value

        #expect(viewModel.state == .loaded(.fixture()) && harness.presentedError == .profileUnavailable)
    }

    /// The conversation lands in Mine before its chat opens (the Chats tab lists it), and the chat is pushed on the
    /// profile's own stack, so Back returns to the profile rather than to the Chats list.
    @Test func messageAddsTheConversationToMineAndOpensItsChatInPlace() async {
        let conversation = SportGroup.conversationFixture()
        let viewModel = makeViewModel()

        await viewModel.message()

        #expect(users.conversationRequests == ["u-2"])
        #expect(harness.store.groups == [conversation] && harness.store.communities.isEmpty, "a room, not one of Home's groups")
        #expect(viewModel.openedConversation == conversation, "the view pushes this chat on its own stack")
        #expect(harness.navigation.selectedTab != .chat && harness.navigation.chatPath.isEmpty, "no tab switch")
        #expect(harness.logs(.info).mentioning("Conversation", conversation.id, "u-2").count == 1)
        #expect(harness.presentedError == nil)
    }

    @Test func aLostRaceIsRepeatedOnceWithoutAPopup() async {
        users.transientConversationErrors = [.tryAgain]
        let viewModel = makeViewModel()

        await viewModel.message()

        #expect(users.conversationRequests == ["u-2", "u-2"])
        #expect(viewModel.openedConversation != nil && harness.presentedError == nil)
        #expect(harness.logs(.info).contains { $0.contains("retrying once") })
    }

    @Test func aFailedStartReachesThePopupAndOpensNothing() async {
        users.conversationResult = .failure(.conversationLimit)
        let viewModel = makeViewModel()

        await viewModel.message()

        #expect(harness.presentedError == .conversationLimit)
        #expect(harness.store.groups.isEmpty && viewModel.openedConversation == nil)
        #expect(!harness.logs(.error).mentioning("conversation", "u-2", "\(AppError.conversationLimit)").isEmpty)
    }

    /// The starter opens one conversation at a time, so the profile needs no flag of its own.
    @Test func aSecondTapWhileOneRunsIsDropped() async {
        let users = users
        users.holdsRequests = true
        let viewModel = makeViewModel()

        let first = Task { await viewModel.message() }
        await settle(until: { users.isHolding })
        await viewModel.message()
        #expect(users.conversationRequests.count == 1 && viewModel.openedConversation == nil)

        users.releaseRequests()
        await first.value
        #expect(viewModel.openedConversation != nil && harness.presentedError == nil)
    }

    @Test func cancellationIsQuiet() async {
        users.thrownError = CancellationError()
        let viewModel = makeViewModel()

        await viewModel.load()
        await viewModel.message()

        #expect(viewModel.state == .loading && harness.presentedError == nil)
        #expect(harness.logs(.error).isEmpty)
    }
}
