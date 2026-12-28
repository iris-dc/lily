import Foundation
import Testing
@testable import lily

/// A group's invites that nobody answered yet: the wire, the routes, who may manage them, and the page's view model
/// (the list, the withdrawal, a lost answer). The mock's rules are in `MockPendingInvitesTests`.
@MainActor
struct PendingInvitesTests {
    /// `GET /api/groups/{id}/invites` as `InviteControllerIt` pins it: two invites, the second from a sender whose
    /// account is gone.
    private static let page = """
    {"items":[{"id":"01ARYZ6S41TSV4RRFFQ69G5FAV","groupId":"g1","inviteeUserId":"sub-2","inviteeName":"Noor",\
    "inviterUserId":"sub-3","inviterName":"Tom","createdAt":"2026-09-25T10:00:00Z","expiresAt":"2026-10-02T10:00:00Z"},\
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FAW","groupId":"g1","inviteeUserId":"sub-4","inviteeName":"Ana",\
    "inviterUserId":"sub-5","createdAt":"2026-09-25T10:00:00Z","expiresAt":"2026-10-02T10:00:00Z"}]}
    """

    private let client = FakeAPIClient()
    private let logger = SpyLogger()
    private let invites = FakePendingInvites()
    private let errorCenter: ErrorCenter
    private let group = SportGroup.fixture(id: "g1", visibility: .private, role: .owner)
    private var remote: RemoteInviteRepository { RemoteInviteRepository(client: client) }
    private var noor: PendingInvite { .fixture(id: "i-2", inviteeUserId: "u-noor", inviteeName: "Noor") }
    private var ana: PendingInvite { .fixture(id: "i-1", inviteeUserId: "u-ana", inviteeName: "Ana", inviterName: nil) }

    init() {
        errorCenter = ErrorCenter(logger: logger)
    }

    private func makeViewModel() -> PendingInvitesViewModel {
        PendingInvitesViewModel(group: group, repository: invites, errorCenter: errorCenter, logger: logger, tryAgainDelay: .zero)
    }

    // MARK: The wire and the routes

    @Test func theContractShapeDecodes() throws {
        let items = try ContractSamples.decode(Page<PendingInvite>.self, from: Self.page).items

        #expect(items.map(\.id) == ["01ARYZ6S41TSV4RRFFQ69G5FAV", "01ARYZ6S41TSV4RRFFQ69G5FAW"])
        #expect(items[0].groupId == "g1" && items[0].inviteeUserId == "sub-2" && items[0].inviteeName == "Noor")
        #expect(items[0].inviterUserId == "sub-3" && items[0].inviterName == "Tom")
        #expect(items[0].createdAt == APIJSONCoding.parseInstant("2026-09-25T10:00:00Z"))
        #expect(items[0].expiresAt == APIJSONCoding.parseInstant("2026-10-02T10:00:00Z"))
        #expect(items[1].inviterUserId == "sub-5" && items[1].inviterName == nil, "the sender's account is gone")
    }

    /// Who sent it and until when, a line each; a sender who is gone is left out.
    @Test func theCaptionsNameTheSenderAndTheLastDay() throws {
        let format = Date.FormatStyle(date: .abbreviated, time: .omitted, locale: Locale(identifier: "en_GB"), timeZone: .gmt)
        let items = try ContractSamples.decode(Page<PendingInvite>.self, from: Self.page).items

        #expect(items[0].captions(formattingDatesWith: format) == ["Invited by Tom", "Until 2 Oct 2026"])
        #expect(items[1].captions(formattingDatesWith: format) == ["Until 2 Oct 2026"])
    }

    @Test func theListIsReadFromTheGroupsInvites() async throws {
        client.responses = [Page(items: [noor, ana])]

        #expect(try await remote.pendingInvites(groupID: "g1") == [noor, ana])
        let request = try #require(client.requests.first)
        #expect(request.method == .get && request.path == "/api/groups/g1/invites")
        #expect(request.body == nil && request.queryItems.isEmpty)
    }

    /// A backend from before the route has the path for the send alone and answers the read `405`; one without
    /// the path answers a bare 404. Either way nothing is served, which is no failure. A 404 with a code (a
    /// private group to an outsider) and every other failure keep their meaning.
    @Test func aBackendWithoutTheRouteServesNothing() async throws {
        client.error = APIError.http(status: 405, body: APIErrorBody(code: "METHOD_NOT_ALLOWED", message: "m"))
        #expect(try await remote.pendingInvites(groupID: "g1") == nil)
        client.error = APIError.http(status: 404, body: APIErrorBody(code: "NOT_FOUND", message: "m"))
        #expect(try await remote.pendingInvites(groupID: "g1") == nil)
        client.error = APIError.http(status: 404, body: nil)
        #expect(try await remote.pendingInvites(groupID: "g1") == nil)

        let coded: [(code: String, expected: AppError)] = [
            ("GROUP_NOT_FOUND", .groupNotFound), ("FORBIDDEN", .insufficientRole), ("NOT_A_MEMBER", .notAMember),
            ("VALIDATION_FAILED", .inviteUnavailable),
        ]
        for (code, expected) in coded {
            let status = code == "GROUP_NOT_FOUND" ? 404 : 403
            client.error = APIError.http(status: status, body: APIErrorBody(code: code, message: "m"))
            await #expect(throws: expected) { try await remote.pendingInvites(groupID: "g1") }
            await #expect(throws: expected) { try await remote.withdrawInvite(groupID: "g1", userID: "sub-2") }
        }
        client.error = APIError.http(status: 500, body: nil)
        await #expect(throws: AppError.inviteUnavailable) { try await remote.pendingInvites(groupID: "g1") }
        client.error = APIError.http(status: 405, body: APIErrorBody(code: "METHOD_NOT_ALLOWED", message: "m"))
        await #expect(throws: AppError.inviteUnavailable, "a write is never read as a missing route") {
            try await remote.withdrawInvite(groupID: "g1", userID: "sub-2")
        }
    }

    /// The withdrawal deletes the person's invite and is answered without a body.
    @Test func aWithdrawalDeletesThePersonsInvite() async throws {
        client.responses = [NoContent()]

        try await remote.withdrawInvite(groupID: "g1", userID: "sub-2")

        let request = try #require(client.requests.first)
        #expect(request.method == .delete && request.path == "/api/groups/g1/invites/sub-2")
        #expect(request.body == nil && request.queryItems.isEmpty)
        client.error = APIError.http(status: 409, body: APIErrorBody(code: "TRY_AGAIN", message: "m"))
        await #expect(throws: AppError.tryAgain) { try await remote.withdrawInvite(groupID: "g1", userID: "sub-2") }
    }

    // MARK: Who manages them

    /// The owner and the admins of a group, the roles that manage its roster; nobody below, outside, in a room, a
    /// conversation or a group chat.
    @Test func theOwnerAndTheAdminsManageTheInvites() {
        #expect(GroupAccess.member(.owner).canManageInvites && GroupAccess.member(.admin).canManageInvites)
        let others: [GroupAccess] = [.member(.member), .guest, .canJoin, .inviteOnly, .full, .conversation, .room,
                                     .groupChat(.owner), .groupChat(.member)]
        #expect(others.allSatisfy { !$0.canManageInvites })
    }

    // MARK: The page

    @Test func theListLoadsAndSaysWhenNothingIsPending() async {
        let viewModel = makeViewModel()
        #expect(viewModel.content == .loading && viewModel.content.phase == .waiting)

        invites.pending = .success([noor, ana])
        await viewModel.load()
        #expect(viewModel.content == .invites && viewModel.invites == [noor, ana] && invites.listRequests == ["g1"])

        invites.pending = .success([])
        await viewModel.load()
        #expect(viewModel.content == .empty && viewModel.content.phase == .arrived && errorCenter.current == nil)
    }

    /// A failed first load offers a retry; a failed reload keeps the list it had. Both reach the popup.
    @Test func aFailedLoadIsSaidAndKeepsWhatWasThere() async {
        let viewModel = makeViewModel()
        invites.pending = .failure(.inviteUnavailable)

        await viewModel.load()
        #expect(viewModel.content == .failed && errorCenter.current?.error == .inviteUnavailable)
        #expect(logger.count(in: .groups, at: .error, mentioning: "pending invites", "g1") == 1)

        invites.pending = .success([noor])
        await viewModel.load()
        invites.pending = .failure(.network)
        await viewModel.load()
        #expect(viewModel.content == .invites && viewModel.invites == [noor] && errorCenter.current?.error == .network)
    }

    /// A backend that does not list them yet has nothing to show, said once in the log.
    @Test func aBackendWithoutTheListShowsNothingPending() async {
        let viewModel = makeViewModel()
        invites.pending = .success(nil)

        await viewModel.load()

        #expect(viewModel.content == .empty && errorCenter.current == nil)
        #expect(logger.count(in: .groups, at: .warning, mentioning: "does not list the invites", "g1") == 1)
    }

    @Test func aWithdrawalTakesTheRowOut() async {
        let viewModel = makeViewModel()
        invites.pending = .success([noor, ana])
        await viewModel.load()

        await viewModel.withdraw(noor)

        #expect(invites.withdrawals.map(\.userID) == ["u-noor"] && invites.withdrawals.first?.groupID == "g1")
        #expect(viewModel.invites == [ana] && !viewModel.isBusy && errorCenter.current == nil)
        #expect(logger.count(in: .groups, at: .info, mentioning: "Withdrawing the invite of u-noor", "g1", "succeeded") == 1)

        await viewModel.withdraw(ana)
        #expect(viewModel.content == .empty)
    }

    /// One `TRY_AGAIN` (another invite was sent meanwhile) is repeated; a refusal is said and the row stays.
    @Test func aRefusedWithdrawalIsSaidAndTheRowStays() async {
        let viewModel = makeViewModel()
        invites.pending = .success([noor])
        await viewModel.load()

        invites.nextWithdrawError = AppError.tryAgain
        await viewModel.withdraw(noor)
        #expect(invites.withdrawals.count == 2 && viewModel.invites.isEmpty, "the repeat landed")

        invites.pending = .success([ana])
        await viewModel.load()
        invites.withdrawError = AppError.insufficientRole
        await viewModel.withdraw(ana)
        #expect(viewModel.invites == [ana] && errorCenter.current?.error == .insufficientRole)
        #expect(logger.count(in: .groups, at: .warning, mentioning: "Withdrawing the invite of u-ana", "failed") == 1)
    }

    /// The backend commits before it answers: a lost answer is read back, and a list without the invite means it
    /// went; one that still lists it is a failure.
    @Test func aLostAnswerIsReadBackBeforeAnyPopup() async {
        let viewModel = makeViewModel()
        invites.pending = .success([noor, ana])
        await viewModel.load()
        invites.withdrawError = AppError.network
        invites.pending = .success([ana])

        await viewModel.withdraw(noor)
        #expect(errorCenter.current == nil && viewModel.invites == [ana] && invites.listRequests.count == 2)

        await viewModel.withdraw(ana)
        #expect(errorCenter.current?.error == .network && viewModel.invites == [ana])
    }
}

/// Scriptable `PendingInviteRepository`: answers `pending`, records every call.
@MainActor
private final class FakePendingInvites: PendingInviteRepository {
    var pending: Result<[PendingInvite]?, AppError> = .success([])
    var withdrawError: (any Error)?
    /// Thrown by the next withdrawal only, ahead of `withdrawError`.
    var nextWithdrawError: (any Error)?
    private(set) var listRequests: [String] = []
    private(set) var withdrawals: [(groupID: String, userID: String)] = []

    func pendingInvites(groupID: String) async throws -> [PendingInvite]? {
        listRequests.append(groupID)
        return try pending.get()
    }

    func withdrawInvite(groupID: String, userID: String) async throws {
        withdrawals.append((groupID, userID))
        if let error = nextWithdrawError {
            nextWithdrawError = nil
            throw error
        }
        if let withdrawError { throw withdrawError }
    }
}

extension PendingInvite {
    static func fixture(id: String = "i-1",
                        inviteeUserId: String = "u-2",
                        inviteeName: String = "Marta",
                        inviterName: String? = "Tom") -> PendingInvite {
        PendingInvite(id: id,
                      groupId: "g1",
                      inviteeUserId: inviteeUserId,
                      inviteeName: inviteeName,
                      inviterUserId: "u-tom",
                      inviterName: inviterName,
                      createdAt: Date(timeIntervalSince1970: 1_800_000_000),
                      expiresAt: Date(timeIntervalSince1970: 1_800_604_800))
    }
}
