import Foundation
import Testing
@testable import lily

/// Whom an invite or a group chat's people may name. The backend answers `USER_NOT_FOUND` for an account that is
/// gone and for somebody the caller shares no group, room or game with alike, so the five routes that name another
/// person read it as "out of reach", the invite sheet lets the person go, and the copy is true of both.
@MainActor
struct InviteReachTests {
    private let client = FakeAPIClient()
    private let harness = GroupHarness()
    private let group = SportGroup.fixture(id: "g", role: .owner)
    private let marta = InviteCandidate.fixture(userId: "u-2", displayName: "Marta")
    private let ayse = InviteCandidate.fixture(userId: "u-3", displayName: "Ayşe")
    private let outOfReach = AppError.overtaken(.personOutOfReach)

    private func openSheet() async -> InvitePeopleViewModel {
        harness.invites.candidatesResult = .success([marta, ayse])
        let viewModel = harness.makeInvitePeopleViewModel(for: group)
        await viewModel.load()
        return viewModel
    }

    @Test func theFiveRoutesThatNameAPersonRestateAnUnknownOne() async {
        client.error = APIError.http(status: 404, body: APIErrorBody(code: "USER_NOT_FOUND", message: "m"))
        let chats = RemoteGroupChatRepository(client: client)

        await #expect(throws: outOfReach) { try await RemoteInviteRepository(client: client).invite(groupID: "g", userID: "u") }
        await #expect(throws: outOfReach) {
            try await RemoteEventInviteRepository(client: client).invite(groupID: "e", userID: "u")
        }
        await #expect(throws: outOfReach) {
            try await RemoteTournamentInviteRepository(client: client).invite(groupID: "t", userID: "u")
        }
        await #expect(throws: outOfReach) { try await chats.create(.fixture()) }
        await #expect(throws: outOfReach) { try await chats.add(userIDs: ["u"], to: "c") }
    }

    /// Where the code is about one account alone it keeps its meaning.
    @Test func aProfileReadStillSaysTheAccountIsGone() async {
        client.error = APIError.http(status: 404, body: APIErrorBody(code: "USER_NOT_FOUND", message: "m"))

        await #expect(throws: AppError.userNotFound) { try await RemoteUserRepository(client: client).profile(userID: "u") }
        #expect(ErrorMessageMapper.message(for: .userNotFound).body == "This account is no longer available.")
    }

    /// The words are true of somebody who left what the two shared and of an account that is gone.
    @Test func theCopyClaimsNeitherReason() {
        let message = ErrorMessageMapper.message(for: outOfReach)

        let body = "You no longer share a group, a tournament, a chat or an event with them, or their account is gone."
        #expect(message.title == "You can't reach this person" && message.body == body)
    }

    @Test func aPersonOutOfReachLeavesTheListWithThePopupAndTheListIsReadAgain() async {
        let viewModel = await openSheet()
        harness.invites.inviteResult = .failure(outOfReach)
        harness.invites.candidatesResult = .success([ayse])

        await viewModel.invite(marta)

        #expect(harness.presentedError == outOfReach && viewModel.visible == [ayse])
        #expect(harness.invites.sentInvites.count == 1, "a refusal is never repeated")
        #expect(harness.invites.candidateRequests == ["g", "g"] && viewModel.sendingUserIDs.isEmpty)
        #expect(harness.logs(.warning).count == 1 && harness.logs(.error).isEmpty, "a state the sheet catches up with")
    }

    /// The row goes even when the list cannot be read again, and the failed read is nobody's second popup.
    @Test func aReloadThatFailsStillLetsThePersonGo() async {
        let viewModel = await openSheet()
        harness.invites.inviteResult = .failure(outOfReach)
        harness.invites.candidatesResult = .failure(.inviteUnavailable)

        await viewModel.invite(marta)

        #expect(harness.presentedError == outOfReach && viewModel.visible == [ayse] && viewModel.content == .people)
        #expect(harness.logs(.warning).count == 2 && harness.logs(.error).isEmpty)
    }

    @Test func anyOtherRefusalKeepsTheRowAndReadsNothing() async {
        let viewModel = await openSheet()
        harness.invites.inviteResult = .failure(.cannotInvite)

        await viewModel.invite(marta)

        #expect(harness.presentedError == .cannotInvite && viewModel.visible == [marta, ayse])
        #expect(harness.invites.candidateRequests == ["g"])
    }
}
