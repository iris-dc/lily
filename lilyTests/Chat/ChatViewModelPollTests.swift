import Foundation
import Testing
@testable import lily

/// Voting shows at once and the answer replaces it; a refusal brings back the poll as it was and reaches the popup;
/// a lost answer asks the poll's state before deciding and keeps what it answered; a poll is sent like a message, in
/// group chats only.
@MainActor
struct ChatViewModelPollTests {
    private let group = SportGroup.fixture(id: "g", channelEpoch: 1, role: .member)
    private let poll = ChatMessage.pollFixture(id: "m1")

    private func makeChat(_ group: SportGroup? = nil) async -> (RealtimeHarness, ChatViewModel) {
        let group = group ?? self.group
        let harness = RealtimeHarness()
        let room = ChatRoomState.fixture(groupID: group.id, messages: [.pollFixture(id: "m1", groupID: group.id)])
        return (harness, await harness.openChat(for: group, room: room, appear: false))
    }

    @Test func aVoteShowsAtOnceAndTheAnswerReplacesIt() async {
        let (harness, viewModel) = await makeChat()
        harness.chat.holdsRequests = true
        let answered = Poll.fixture(myVotes: ["1"], votes: [3, 4], totalVoters: 7)
        harness.chat.polls.voteResults = [.success(VoteResult(messageId: "m1", poll: answered, pollRevision: 1))]

        let vote = Task { await viewModel.vote(in: poll, for: ["1"]) }
        await settle(until: { harness.chat.isHolding })
        #expect(viewModel.room.messages.first?.poll?.myVotes == ["1"], "shown before the answer")
        #expect(viewModel.room.messages.first?.poll?.totalVoters == 5)

        harness.chat.releaseRequests()
        await vote.value
        #expect(viewModel.room.messages.first?.poll == answered && viewModel.room.pollRevision == 1)
        #expect(harness.chatLogs(.info).mentioning(["Vote of 1 options", "m1"]).count == 1)
    }

    @Test func aRefusedVoteBringsThePollBackAndReachesThePopup() async {
        let (harness, viewModel) = await makeChat()
        harness.chat.polls.voteResults = [.failure(AppError.notAPoll)]

        await viewModel.vote(in: poll, for: ["0"])

        #expect(viewModel.room.messages.first?.poll == .fixture())
        #expect(harness.errorCenter.current?.error == .notAPoll)
        #expect(harness.chatLogs(.warning).mentioning(["Voting failed"]).count == 1, "a refusal the room expects")
    }

    /// The backend commits before it answers: the poll's state says the vote is in, so no popup.
    @Test func aLostAnswerWhoseVoteLandedShowsNoPopup() async {
        let (harness, viewModel) = await makeChat()
        harness.chat.polls.voteResults = [.failure(AppError.network)]
        let landed = Poll.fixture(myVotes: ["1"], votes: [3, 2], totalVoters: 5)
        harness.chat.polls.pollStates = [.success(PollStates(items: [PollState(messageId: "m1", poll: landed)], pollRevision: 3))]

        await viewModel.vote(in: poll, for: ["1"])

        #expect(viewModel.room.messages.first?.poll == landed && harness.errorCenter.current == nil)
    }

    /// The vote route's fallback for a 5xx is `voteFailed`, and the backend commits before it answers: checked first.
    @Test func aServerErrorOnTheVoteIsCheckedBeforeAnyPopup() async {
        let (harness, viewModel) = await makeChat()
        harness.chat.polls.voteResults = [.failure(AppError.voteFailed)]
        let landed = Poll.fixture(myVotes: ["1"], votes: [3, 2], totalVoters: 5)
        harness.chat.polls.pollStates = [.success(PollStates(items: [PollState(messageId: "m1", poll: landed)], pollRevision: 3))]

        await viewModel.vote(in: poll, for: ["1"])

        #expect(viewModel.room.messages.first?.poll == landed && harness.errorCenter.current == nil)
        #expect(harness.chatLogs(.warning).mentioning(["Vote in poll m1", "outcome unknown", "reading back"]).count == 1)
    }

    /// The refresh could not say: the poll as it was comes back with the popup.
    @Test func aLostAnswerWhoseRefreshFailedBringsThePollBack() async {
        let (harness, viewModel) = await makeChat()
        harness.chat.polls.voteResults = [.failure(AppError.network)]
        harness.chat.polls.pollStates = [.failure(AppError.chatUnavailable)]

        await viewModel.vote(in: poll, for: ["1"])

        #expect(viewModel.room.messages.first?.poll == .fixture() && harness.errorCenter.current?.error == .network)
        #expect(harness.chatLogs(.warning).mentioning(["Could not read back", "Vote in poll m1"]).count == 1)
    }

    @Test func aLostAnswerWhoseRefreshNamesNoPollBringsThePollBack() async {
        let (harness, viewModel) = await makeChat()
        harness.chat.polls.voteResults = [.failure(AppError.network)]
        harness.chat.polls.pollStates = [.success(PollStates(items: [], pollRevision: 0))]

        await viewModel.vote(in: poll, for: ["1"])

        #expect(viewModel.room.messages.first?.poll == .fixture() && harness.errorCenter.current?.error == .network)
    }

    @Test func aVoteThatLostARaceIsSentOnceMore() async {
        let (harness, viewModel) = await makeChat()
        let answered = Poll.fixture(myVotes: ["1"], votes: [3, 2], totalVoters: 5)
        harness.chat.polls.voteResults = [.failure(AppError.tryAgain),
                                          .success(VoteResult(messageId: "m1", poll: answered, pollRevision: 1))]

        await viewModel.vote(in: poll, for: ["1"])

        #expect(harness.chat.polls.votes.count == 2 && viewModel.room.messages.first?.poll == answered)
        #expect(harness.chatLogs(.info).mentioning(["lost a race"]).count == 1)
    }

    @Test func aDeletedPollTakesNoVote() async {
        let (harness, viewModel) = await makeChat()
        viewModel.mutateRoom { $0.markDeleted(id: "m1") }

        await viewModel.vote(in: poll, for: ["1"])

        #expect(harness.chat.polls.votes.isEmpty && !viewModel.canRetractVote(in: poll))
    }

    /// The refresh is the backend's word: other voters' counts stay on screen, the popup explains the lost vote.
    @Test func aLostAnswerWhoseVoteDidNotLandKeepsTheRefreshedCounts() async {
        let (harness, viewModel) = await makeChat()
        harness.chat.polls.voteResults = [.failure(AppError.network)]
        let refreshed = Poll.fixture(votes: [4, 1], totalVoters: 5)
        let states = PollStates(items: [PollState(messageId: "m1", poll: refreshed)], pollRevision: 0)
        harness.chat.polls.pollStates = [.success(states)]

        await viewModel.vote(in: poll, for: ["1"])

        #expect(viewModel.room.messages.first?.poll == refreshed && harness.errorCenter.current?.error == .network)
    }

    @Test func takingTheVoteBackSendsNoOptions() async {
        let (harness, viewModel) = await makeChat()
        harness.chat.polls.voteResults = [.success(VoteResult(messageId: "m1", poll: .fixture(), pollRevision: 1))]
        viewModel.mutateRoom { $0.applyPoll(messageID: "m1", poll: .fixture(myVotes: ["0"])) }
        #expect(viewModel.canRetractVote(in: poll))

        await viewModel.retractVote(in: poll)

        #expect(harness.chat.polls.votes.map(\.optionIDs) == [[]] && !viewModel.canRetractVote(in: poll))
    }

    @Test func aPollIsSentAloneThroughThePendingBubble() async throws {
        let (harness, viewModel) = await makeChat()
        let draft = PollDraft(question: "Which court?", options: ["1", "3"], isAnonymous: false, allowsMultipleAnswers: true)

        await viewModel.sendPoll(draft)

        let sent = try #require(harness.chat.sentDrafts.first)
        #expect(sent.poll == draft && sent.payload.text == nil && sent.payload.poll?.isAnonymous == false)
    }

    /// The sheet has closed when the composer turns out shut: the poll stands as an unsent bubble, and Retry
    /// sends it once the cooldown is over.
    @Test func aPollSentDuringTheCooldownIsNotLost() async throws {
        let (harness, viewModel) = await makeChat()
        viewModel.draft.text = "too many"
        harness.chat.sendErrors = [AppError.rateLimited(retryAfter: 20)]
        await viewModel.send()
        #expect(viewModel.isCoolingDown)
        let draft = PollDraft(question: "Which court?", options: ["1", "3"])

        await viewModel.sendPoll(draft)

        let bubble = try #require(viewModel.pending.last)
        #expect(bubble.poll == draft && bubble.hasFailed && bubble.canRetry, "kept with Retry, not dropped with its sheet")
        #expect(harness.chat.sentDrafts.count == 1, "nothing goes out while the composer is shut")
        #expect(harness.chatLogs(.info).filter { $0.contains("kept unsent in group g") }.count == 1)

        harness.clock.advance(by: 21)
        await viewModel.retry(bubble)
        #expect(harness.chat.sentDrafts.last?.poll == draft && viewModel.pending.count == 1, "the first line still waits")
    }

    @Test func pollsAreForGroupChatsOnly() async {
        let (_, inGroup) = await makeChat()
        let (harness, inConversation) = await makeChat(.conversationFixture(id: "c"))

        #expect(inGroup.canCreatePolls && !inConversation.canCreatePolls)
        await inConversation.sendPoll(PollDraft(question: "Q", options: ["a", "b"]))
        #expect(harness.chat.sentDrafts.isEmpty)
    }

    @Test func theVotersOfAPublicPollAreAskedForAndARefusalReachesThePopup() async {
        let (harness, viewModel) = await makeChat()
        let voters = PollVoters(options: [.init(id: "0", voters: [.init(userId: "u-3", name: "Jonas")])])
        harness.chat.polls.voters = [.success(voters), .failure(AppError.pollAnonymous)]

        #expect(await viewModel.voters(of: poll) == voters)
        #expect(await viewModel.voters(of: poll) == nil && harness.errorCenter.current?.error == .pollAnonymous)
        #expect(harness.chat.polls.voterRequests == ["m1", "m1"])
    }
}
