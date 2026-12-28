import Foundation
import Testing
@testable import lily

/// The two routes of a started tournament's room on the wire: the paths, the empty answers, and the group codes the
/// backend refuses with, restated as the room's own rules and worded for a tournament's chat.
@MainActor
struct RemoteTournamentRoomTests {
    private let client = FakeAPIClient()

    private var repository: RemoteTournamentRepository { RemoteTournamentRepository(client: client) }

    private func refuse(_ status: Int, _ code: String, retryAfter: TimeInterval? = nil) {
        client.error = APIError.http(status: status, body: APIErrorBody(code: code, message: "m"), retryAfter: retryAfter)
    }

    @Test func theRoutesNameThePlayerInThePathAndSendNoBody() async throws {
        client.responses = [NoContent(), NoContent(), NoContent()]

        try await repository.leaveRoom(id: "t", userID: "u-1")
        try await repository.removeFromRoom(id: "t", userID: "u-2")
        try await repository.rejoinRoom(id: "t", userID: "u-1")

        #expect(client.requests.map(\.method) == [.delete, .delete, .post])
        #expect(client.requests.map(\.path) == ["/api/tournaments/t/room/members/u-1",
                                                "/api/tournaments/t/room/members/u-2",
                                                "/api/tournaments/t/room/members/u-1"])
        #expect(client.requests.allSatisfy { $0.body == nil && $0.queryItems.isEmpty })
    }

    /// `403 BANNED` on a return is a removal from the chat, the organiser's or an operator's: never a group's
    /// ban, and worded without naming who removed.
    @Test func aReturnRefusedAsBannedIsARemovalFromTheChat() async {
        refuse(403, "BANNED")

        await #expect(throws: AppError.tournamentRoom(.removedFromChat)) {
            try await repository.rejoinRoom(id: "t", userID: "u-1")
        }
        let message = ErrorMessageMapper.message(for: .tournamentRoom(.removedFromChat))
        #expect(message.title == "You can't rejoin this chat")
        #expect(message.body == "You were removed from this tournament's chat.")
    }

    /// `403 NOT_A_MEMBER` speaks of whoever the route named: the caller on their own leave and return, the player
    /// on the organiser's removal.
    @Test func aMissingPlaceIsSaidOfWhoeverTheRouteNamed() async {
        refuse(403, "NOT_A_MEMBER")

        await #expect(throws: AppError.tournamentRoom(.notInChat)) { try await repository.leaveRoom(id: "t", userID: "u-1") }
        await #expect(throws: AppError.tournamentRoom(.notInChat)) { try await repository.rejoinRoom(id: "t", userID: "u-1") }
        await #expect(throws: AppError.tournamentRoom(.personNotInChat)) {
            try await repository.removeFromRoom(id: "t", userID: "u-2")
        }
        let own = ErrorMessageMapper.message(for: .tournamentRoom(.notInChat))
        #expect(own.title == "Not in this chat" && own.body == "You're not in this tournament's chat.")
    }

    /// `403 FORBIDDEN` is the registration window on both routes, and `409 OWNER_CANNOT_LEAVE` the organiser's own
    /// place; neither reads as a group's admins or a group's owner.
    @Test func theWindowAndTheOrganisersPlaceAreSaidOfTheTournament() async {
        refuse(403, "FORBIDDEN")
        await #expect(throws: AppError.tournamentRoom(.followsEntry)) { try await repository.leaveRoom(id: "t", userID: "u-1") }
        await #expect(throws: AppError.tournamentRoom(.followsEntry)) { try await repository.rejoinRoom(id: "t", userID: "u-1") }

        refuse(409, "OWNER_CANNOT_LEAVE")
        await #expect(throws: AppError.tournamentRoom(.organizerStays)) {
            try await repository.removeFromRoom(id: "t", userID: "u-1")
        }

        let window = ErrorMessageMapper.message(for: .tournamentRoom(.followsEntry))
        #expect(window.title == "Registration is still open")
        #expect(window.body == "Until the tournament starts, its chat comes and goes with your entry.")
        let organiser = ErrorMessageMapper.message(for: .tournamentRoom(.organizerStays))
        #expect(organiser.title == "You organise this tournament")
        #expect(organiser.body == "The organiser can't leave their own tournament's chat.")
    }

    // MARK: The organiser's removals and the undo of one

    @Test func theListIsReadAndTheUndoNamesThePlayerInThePath() async throws {
        let dev = RoomRemoval(userId: "u-2", displayName: "Dev", leftAt: Date(timeIntervalSince1970: 1_799_000_000))
        client.responses = [Page(items: [dev]), NoContent()]

        let removals = try await repository.roomRemovals(id: "t")
        try await repository.allowBackIntoRoom(id: "t", userID: "u-2")

        #expect(removals == [dev])
        #expect(client.requests.map(\.method) == [.get, .delete])
        #expect(client.requests.map(\.path) == ["/api/tournaments/t/room/removals", "/api/tournaments/t/room/removals/u-2"])
        #expect(client.requests.allSatisfy { $0.body == nil && $0.queryItems.isEmpty })
    }

    /// `403 FORBIDDEN` on the undo is the removal, which is not the organiser's own; never the registration
    /// window the room's other routes read it as. `403 NOT_A_MEMBER` is said of the person named.
    @Test func theUndosRefusalsAreSaidOfTheRemoval() async {
        refuse(403, "FORBIDDEN")
        await #expect(throws: AppError.tournamentRoom(.removalNotOrganizers)) {
            try await repository.allowBackIntoRoom(id: "t", userID: "u-2")
        }

        refuse(403, "NOT_A_MEMBER")
        await #expect(throws: AppError.tournamentRoom(.personNotInChat)) {
            try await repository.allowBackIntoRoom(id: "t", userID: "u-2")
        }
    }

    @Test func theSharedAnswersOfTheListAndTheUndoStayWhatTheyAre() async {
        refuse(403, "NOT_ORGANIZER")
        await #expect(throws: AppError.notOrganizer) { try await repository.roomRemovals(id: "t") }
        await #expect(throws: AppError.notOrganizer) { try await repository.allowBackIntoRoom(id: "t", userID: "u-2") }

        refuse(404, "TOURNAMENT_NOT_FOUND")
        await #expect(throws: AppError.tournamentNotFound) { try await repository.roomRemovals(id: "t") }
        await #expect(throws: AppError.tournamentNotFound) { try await repository.allowBackIntoRoom(id: "t", userID: "u-2") }

        refuse(403, "ACCOUNT_SUSPENDED")
        await #expect(throws: AppError.accountSuspended) { try await repository.allowBackIntoRoom(id: "t", userID: "u-2") }

        refuse(409, "TRY_AGAIN")
        await #expect(throws: AppError.tryAgain) { try await repository.allowBackIntoRoom(id: "t", userID: "u-2") }

        refuse(429, "RATE_LIMITED", retryAfter: 30)
        await #expect(throws: AppError.rateLimited(retryAfter: 30)) { try await repository.roomRemovals(id: "t") }

        client.error = APIError.http(status: 500, body: nil)
        await #expect(throws: AppError.tournamentsUnavailable) { try await repository.roomRemovals(id: "t") }
        await #expect(throws: AppError.tournamentActionFailed) { try await repository.allowBackIntoRoom(id: "t", userID: "u-2") }
    }

    /// What the room's routes share with every tournament write keeps its meaning.
    @Test func theOtherAnswersStayWhatTheyAre() async {
        refuse(403, "NOT_ORGANIZER")
        await #expect(throws: AppError.notOrganizer) { try await repository.removeFromRoom(id: "t", userID: "u-2") }

        refuse(404, "TOURNAMENT_NOT_FOUND")
        await #expect(throws: AppError.tournamentNotFound) { try await repository.leaveRoom(id: "t", userID: "u-1") }

        refuse(409, "TRY_AGAIN")
        await #expect(throws: AppError.tryAgain) { try await repository.leaveRoom(id: "t", userID: "u-1") }

        refuse(429, "RATE_LIMITED", retryAfter: 120)
        await #expect(throws: AppError.rateLimited(retryAfter: 120)) { try await repository.rejoinRoom(id: "t", userID: "u-1") }

        refuse(403, "ACCOUNT_SUSPENDED")
        await #expect(throws: AppError.accountSuspended) { try await repository.rejoinRoom(id: "t", userID: "u-1") }

        client.error = APIError.http(status: 500, body: nil)
        await #expect(throws: AppError.tournamentActionFailed) { try await repository.leaveRoom(id: "t", userID: "u-1") }
    }

    /// The same codes on the tournament's other routes keep the reading they had: only the room's routes restate.
    @Test func aRoomsReadingStaysOnTheRoomsRoutes() async {
        refuse(403, "NOT_A_MEMBER")
        await #expect(throws: AppError.notAMember) { try await repository.start(id: "t") }

        refuse(409, "OWNER_CANNOT_LEAVE")
        await #expect(throws: AppError.ownerCannotLeave) { try await repository.cancel(id: "t") }
    }

    /// Every refusal of the room is one a stale screen earned: logged at warning, and the fresh detail is read.
    @Test(arguments: TournamentRoomFailure.allCases)
    func everyRefusalOfTheRoomIsAnExpectedOne(failure: TournamentRoomFailure) {
        let error = AppError.tournamentRoom(failure)

        #expect(error.isTournamentRefusal && error.isWorthAFreshDetail && !error.leavesTournamentWriteOutcomeUnknown)
        #expect(ErrorMessageMapper.message(for: error) != ErrorMessageMapper.unknownMessage)
    }
}
