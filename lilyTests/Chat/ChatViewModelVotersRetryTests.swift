import Foundation
import Testing
@testable import lily

/// The voters of a public poll are a read the backend may refuse with `TRY_AGAIN` (it could not ask which voters'
/// accounts still stand, and answers no name it could not check): the read is asked once more by itself, and a
/// second refusal is the read's own failure, never the copy of a lost race.
@MainActor
struct ChatViewModelVotersRetryTests {
    private let group = SportGroup.fixture(id: "g", channelEpoch: 1, role: .member)
    private let poll = ChatMessage.pollFixture(id: "m1")

    private func makeChat() async -> (RealtimeHarness, ChatViewModel) {
        let harness = RealtimeHarness()
        let room = ChatRoomState.fixture(groupID: group.id, messages: [.pollFixture(id: "m1", groupID: group.id)])
        return (harness, await harness.openChat(for: group, room: room, appear: false))
    }

    /// The answer may name a voter under the backend's placeholder: an account that is gone votes on as "Player".
    @Test func aRefusedReadIsAskedOnceMoreAndItsAnswerShown() async {
        let (harness, viewModel) = await makeChat()
        let gone = PollVoters.Voter(userId: "u-3", name: AppConfig.DisplayName.backendDefault)
        let voters = PollVoters(options: [.init(id: "0", voters: [gone])])
        harness.chat.polls.voters = [.failure(AppError.tryAgain), .success(voters)]

        #expect(await viewModel.voters(of: poll) == voters)
        #expect(harness.chat.polls.voterRequests == ["m1", "m1"] && harness.errorCenter.current == nil)
    }

    @Test func aSecondRefusalIsTheReadsOwnFailure() async {
        let (harness, viewModel) = await makeChat()
        harness.chat.polls.voters = [.failure(AppError.tryAgain), .failure(AppError.tryAgain)]

        #expect(await viewModel.voters(of: poll) == nil)
        #expect(harness.errorCenter.current?.error == .chatUnavailable, "never the lost race's words about a tap")
        #expect(harness.chat.polls.voterRequests == ["m1", "m1"], "one repeat, no more")
    }

    @Test func anyOtherRefusalIsNotRepeated() async {
        let (harness, viewModel) = await makeChat()
        harness.chat.polls.voters = [.failure(AppError.pollAnonymous), .success(PollVoters(options: []))]

        #expect(await viewModel.voters(of: poll) == nil && harness.errorCenter.current?.error == .pollAnonymous)
        #expect(harness.chat.polls.voterRequests == ["m1"])
    }
}
