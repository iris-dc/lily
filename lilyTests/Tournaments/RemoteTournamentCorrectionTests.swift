import Foundation
import Testing
@testable import lily

/// The confirmation that names its score, the organiser's correction and the hand-added player's id on the wire.
@MainActor
struct RemoteTournamentCorrectionTests {
    private let client = FakeAPIClient()
    private let detail = TournamentDetail.fixture()

    private var repository: RemoteTournamentRepository { RemoteTournamentRepository(client: client) }

    /// `TRY_AGAIN` on a confirmation that names its score means the report standing is another one: it reaches the
    /// caller as that, so nothing repeats it as the race the code means on every other write.
    @Test func aConfirmationsTryAgainIsTheReportThatChanged() async {
        client.error = APIError.http(status: 409, body: APIErrorBody(code: "TRY_AGAIN", message: "m"))

        await #expect(throws: AppError.overtaken(.reportChanged)) {
            try await repository.confirm(id: "t", matchID: "r01p001", scoreA: 3, scoreB: 1)
        }
        await #expect(throws: AppError.tryAgain, "a report's own race stays one") {
            try await repository.report(id: "t", matchID: "r01p001", scoreA: 3, scoreB: 1)
        }
        client.error = APIError.http(status: 409, body: APIErrorBody(code: "MATCH_NOT_READY", message: "m"))
        await #expect(throws: AppError.matchNotReady) {
            try await repository.confirm(id: "t", matchID: "r01p001", scoreA: 3, scoreB: 1)
        }
    }

    @Test func aCorrectionPutsAScoreOrAWinnerToItsRoute() async throws {
        client.responses = [detail, detail]

        _ = try await repository.correct(id: "t", matchID: "r01p001", .score(scoreA: 1, scoreB: 3))
        _ = try await repository.correct(id: "t", matchID: "r01p001", .walkover(winnerEntryID: "e2"))

        #expect(client.requests.map(\.method) == [.put, .put])
        #expect(client.requests.map(\.path) == Array(repeating: "/api/tournaments/t/matches/r01p001/correction", count: 2))
        #expect(client.requests[0].body as? MatchCorrectionPayload == MatchCorrectionPayload(.score(scoreA: 1, scoreB: 3)))
        #expect(client.requests[1].body as? MatchCorrectionPayload == MatchCorrectionPayload(.walkover(winnerEntryID: "e2")))
    }

    /// The correction's own code, the ones it shares, and a race on it, which stays safe to repeat.
    @Test func aCorrectionsRefusalsBecomeTheirErrors() async {
        let cases: [(code: String, expected: AppError)] = [
            ("LATER_MATCH_PLAYED", .overtaken(.laterMatchPlayed)), ("MATCH_NOT_READY", .matchNotReady),
            ("NOT_ORGANIZER", .notOrganizer), ("DRAW_NOT_ALLOWED", .drawNotAllowed),
            ("VALIDATION_FAILED", .tournamentActionFailed), ("TRY_AGAIN", .tryAgain),
        ]
        for testCase in cases {
            client.error = APIError.http(status: 409, body: APIErrorBody(code: testCase.code, message: "m"))
            await #expect(throws: testCase.expected, "\(testCase.code)") {
                try await repository.correct(id: "t", matchID: "r01p001", .score(scoreA: 1, scoreB: 3))
            }
        }
    }

    /// `{name, clientMemberId}`: the id the add chose, as it was chosen.
    @Test func aHandAddedPlayerGoesOutUnderTheIdTheAddChose() async throws {
        client.responses = [TournamentEntry.fixture()]
        let chosen = "3F2504E0-4F89-11D3-9A0C-0305E82C3301"

        _ = try await repository.addMember(id: "t", entryID: "e1", name: "Ola", clientMemberID: chosen)

        let request = try #require(client.requests.first)
        #expect(request.method == .post && request.path == "/api/tournaments/t/entries/e1/members/manual")
        let body = try #require(request.body as? ManualMemberPayload)
        #expect(body == ManualMemberPayload(name: "Ola", clientMemberId: chosen))
        let json = try ContractSamples.jsonObject(of: body)
        #expect(Set(json.keys) == ["name", "clientMemberId"])
    }
}
