import Foundation
import Testing
@testable import lily

@MainActor
struct RemoteProfileRepositoryTests {
    private let client = FakeAPIClient()

    private var repository: RemoteProfileRepository { RemoteProfileRepository(client: client) }

    @Test func profileGetsTheProfileRoute() async throws {
        let profile = try ContractSamples.decode(Profile.self, from: ContractSamples.profile())
        client.responses = [profile]

        let answer = try await repository.profile()

        #expect(answer == profile && profile.userId == "u-1" && profile.displayName == "Apple Tester")
        let request = try #require(client.requests.first)
        #expect(request.method == .get && request.path == "/api/profile" && request.queryItems.isEmpty)
        #expect(request.body == nil)
    }

    @Test func updateDisplayNamePutsTheBodyToTheProfileRoute() async throws {
        let answer = Profile.fixture(displayName: "Alex Kim")
        client.responses = [answer]

        let updated = try await repository.updateDisplayName("Alex Kim")

        #expect(updated == answer)
        let request = try #require(client.requests.first)
        #expect(request.method == .put && request.path == "/api/profile")
        #expect(request.body as? ProfileUpdateRequest == ProfileUpdateRequest(displayName: "Alex Kim"))
        let json = try ContractSamples.jsonObject(of: ProfileUpdateRequest(displayName: "Alex Kim"), as: String.self)
        #expect(json == ["displayName": "Alex Kim"], "the bio is left out, never sent as null")
    }

    /// The bio travels alone, a blank included (it clears); the answer is the profile with the bio as stored.
    @Test func updateBioPutsTheBioAloneToTheProfileRoute() async throws {
        let answer = Profile.fixture(displayName: "Alex Kim", bio: "Padel on Sundays.")
        client.responses = [answer]

        let updated = try await repository.updateBio("Padel on Sundays.")

        #expect(updated == answer)
        let request = try #require(client.requests.first)
        #expect(request.method == .put && request.path == "/api/profile")
        let json = try ContractSamples.jsonObject(of: ProfileUpdateRequest(bio: "Padel on Sundays."), as: String.self)
        #expect(json == ["bio": "Padel on Sundays."], "the name is left out, never sent as null")
        let blank = try ContractSamples.jsonObject(of: ProfileUpdateRequest(bio: ""), as: String.self)
        #expect(blank == ["bio": ""])
    }

    /// The interests travel alone as wire names, an empty list included (the answer none).
    @Test func updateInterestsPutsTheInterestsAloneToTheProfileRoute() async throws {
        let answer = Profile.fixture(interests: [.padel, .tableTennis])
        client.responses = [answer]

        let updated = try await repository.updateInterests([.padel, .tableTennis])

        #expect(updated == answer)
        let request = try #require(client.requests.first)
        #expect(request.method == .put && request.path == "/api/profile")
        #expect(request.body as? ProfileUpdateRequest == ProfileUpdateRequest(interests: [.padel, .tableTennis]))
        let body = ProfileUpdateRequest(interests: [.padel, .tableTennis])
        let json = try ContractSamples.jsonObject(of: body, as: [String].self)
        #expect(json == ["interests": ["padel", "table_tennis"]], "the name and the bio are left out, never sent as null")
        let none = try ContractSamples.jsonObject(of: ProfileUpdateRequest(interests: []), as: [String].self)
        #expect(none == ["interests": []])
    }

    /// The contract's profile never asked about interests, with the answer none, and with a choice that names a type
    /// this build does not know, which is kept by name.
    @Test func theContractProfileDecodesItsInterests() throws {
        let neverAsked = try ContractSamples.decode(Profile.self, from: ContractSamples.profile())
        #expect(neverAsked.interests == nil)
        let none = try ContractSamples.decode(Profile.self, from: ContractSamples.profile(interests: "[]"))
        #expect(none.interests?.isEmpty == true)
        let sample = ContractSamples.profile(interests: #"["padel","table_tennis","quidditch"]"#)
        let chosen = try ContractSamples.decode(Profile.self, from: sample)
        #expect(chosen.interests == [.padel, .tableTennis, .unknown("quidditch")])
    }

    /// The contract's profile with and without a bio.
    @Test func theContractProfileDecodesWithAndWithoutABio() throws {
        let bare = try ContractSamples.decode(Profile.self, from: ContractSamples.profile())
        #expect(bare.bio == nil)
        let written = try ContractSamples.decode(Profile.self, from: ContractSamples.profile(bio: "Padel on Sundays."))
        #expect(written.bio == "Padel on Sundays." && written.displayName == "Apple Tester")
    }

    /// The callers log and show what they catch, so it must be a clean `AppError`: a transport failure stays `.network`,
    /// a codeless failure becomes the route's own case, a backend code its case.
    @Test func failuresWithoutACodeMapToTheRoutesOwnCases() async {
        client.error = URLError(.notConnectedToInternet)
        await #expect(throws: AppError.network) { try await repository.profile() }

        client.error = APIError.http(status: 500, body: nil, retryAfter: nil)
        await #expect(throws: AppError.profileUnavailable) { try await repository.profile() }
        await #expect(throws: AppError.profileUpdateFailed) { try await repository.updateDisplayName("Alex") }
        await #expect(throws: AppError.aboutUpdateFailed) { try await repository.updateBio("Padel") }
        await #expect(throws: AppError.interestsUpdateFailed) { try await repository.updateInterests([.padel]) }

        client.error = APIError.http(status: 400, body: APIErrorBody(code: "CONTENT_REJECTED", message: "m"), retryAfter: nil)
        await #expect(throws: AppError.contentRejected) { try await repository.updateDisplayName("x") }
        await #expect(throws: AppError.contentRejected) { try await repository.updateBio("x") }
    }

    /// A suspended account's bio is refused as `403 ACCOUNT_SUSPENDED`: the code the bio editor reads to say who
    /// sees the text. Another `403` is not it.
    @Test func aSuspendedAccountsBioIsRefusedUnderItsOwnCode() async {
        client.error = APIError.http(status: 403, body: APIErrorBody(code: "ACCOUNT_SUSPENDED", message: "m"), retryAfter: nil)
        await #expect(throws: AppError.accountSuspended) { try await repository.updateBio("Padel on Mondays.") }
        #expect(ProfileField.bio.expects(.accountSuspended) && !ProfileField.displayName.expects(.accountSuspended))

        client.error = APIError.http(status: 403, body: APIErrorBody(code: "FORBIDDEN", message: "m"), retryAfter: nil)
        await #expect(throws: AppError.insufficientRole) { try await repository.updateBio("Padel on Mondays.") }
        #expect(!ProfileField.bio.expects(.insufficientRole))
    }
}
