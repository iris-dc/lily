import Foundation
import Testing
@testable import lily

@MainActor
struct RemotePremiumRepositoryTests {
    private let client = FakeAPIClient()

    private var repository: RemotePremiumRepository { RemotePremiumRepository(client: client) }

    @Test func theStateIsReadFromThePremiumRoute() async throws {
        let state = PremiumState.premium(until: PremiumSamples.later)
        client.responses = [state]

        #expect(try await repository.state() == state)
        let request = try #require(client.requests.first)
        #expect(request.method == .get && request.path == "/api/me/premium" && request.queryItems.isEmpty)
    }

    /// "No member" would draw the offer, and the same backend could not activate what it sold.
    @Test func aBackendWithoutTheRouteLeavesTheStateUnknown() async {
        client.error = APIError.http(status: 404, body: APIErrorBody(code: "NOT_FOUND", message: "m"), retryAfter: nil)

        await #expect(throws: AppError.premium(.unavailable)) { try await repository.state() }
    }

    @Test func aFailedReadIsPremiumUnavailable() async {
        client.error = APIError.http(status: 500, body: nil, retryAfter: nil)

        await #expect(throws: AppError.premium(.unavailable)) { try await repository.state() }
    }

    @Test func aClaimPostsTheSignedTransaction() async throws {
        let state = PremiumState.premium(until: PremiumSamples.later)
        client.responses = [state]

        #expect(try await repository.claim(signedTransaction: "jws") == state)
        let request = try #require(client.requests.first)
        #expect(request.method == .post && request.path == "/api/me/premium/apple")
        #expect(request.body as? PremiumClaim == PremiumClaim(signedTransaction: "jws"))
    }

    @Test(arguments: [("PURCHASE_INVALID", 400, AppError.premium(.notVerified)),
                      ("PURCHASE_NOT_YOURS", 409, AppError.premium(.notYours)),
                      ("PREMIUM_UNAVAILABLE", 503, AppError.premium(.unavailable))])
    func aRefusedClaimKeepsItsReason(code: String, status: Int, expected: AppError) async {
        client.error = APIError.http(status: status, body: APIErrorBody(code: code, message: "m"), retryAfter: nil)

        await #expect(throws: expected) { try await repository.claim(signedTransaction: "jws") }
    }

    /// The purchase is paid by then, so the copy says so rather than "something went wrong".
    @Test func aClaimThatFailedWithoutAReasonIsAnActivationFailure() async {
        client.error = APIError.http(status: 500, body: nil, retryAfter: nil)

        await #expect(throws: AppError.premium(.activationFailed)) { try await repository.claim(signedTransaction: "jws") }
    }
}

struct PremiumWireTests {
    private func decode(_ json: String) throws -> PremiumState {
        try APIJSONCoding.makeDecoder().decode(PremiumState.self, from: Data(json.utf8))
    }

    @Test func anAccountWithoutASubscriptionDecodes() throws {
        #expect(try decode(#"{"premium": false}"#) == .none)
    }

    @Test func aSubscriptionDecodesWithItsInstant() throws {
        let state = try decode("""
        {"premium": true,
         "subscription": {"source": "apple", "productId": "iris.lily.premium.monthly", "expiresAt": "2027-01-19T10:00:00Z"}}
        """)

        #expect(state.premium)
        #expect(state.subscription?.source == .apple)
        #expect(state.subscription?.productId == "iris.lily.premium.monthly")
        #expect(state.subscription?.expiresAt == Date(timeIntervalSince1970: 1_800_352_800))
    }

    @Test func aTrialAndAMemberNumberDecodeWhereTheBackendSendsThem() throws {
        let state = try decode("""
        {"premium": false, "memberNumber": 42,
         "subscription": {"source": "apple", "productId": "p", "expiresAt": "2027-01-19T10:00:00Z", "trial": true}}
        """)

        #expect(state.memberNumber == 42 && state.lapsed?.trial == true)
        #expect(try decode(#"{"premium": false, "memberNumber": 3}"#).lapsed == nil, "a number without a record")
    }

    @Test func anotherPersonsProfileSaysWhetherTheyAreAMember() throws {
        let decoder = APIJSONCoding.makeDecoder()
        let member = try decoder.decode(UserProfile.self, from: Data("""
        {"userId": "u-2", "displayName": "Anna", "premium": true, "sharedGroups": []}
        """.utf8))
        let other = try decoder.decode(UserProfile.self, from: Data("""
        {"userId": "u-3", "displayName": "Piotr", "sharedGroups": []}
        """.utf8))

        #expect(member.premium && !other.premium)
    }

    @Test func aStoreThisBuildDoesNotKnowIsKeptByName() throws {
        let state = try decode("""
        {"premium": true, "subscription": {"source": "google", "productId": "p", "expiresAt": "2027-01-19T10:00:00Z"}}
        """)

        #expect(state.subscription?.source == .unknown("google"))
    }
}
