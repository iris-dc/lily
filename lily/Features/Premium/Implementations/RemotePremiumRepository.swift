import Foundation

final class RemotePremiumRepository: PremiumRepository {
    private let client: any APIClient

    init(client: any APIClient) {
        self.client = client
    }

    /// A backend that does not serve the route yet has no Premium to report.
    func state() async throws -> PremiumState {
        let request = APIRequest<PremiumState>.get(AppConfig.API.Paths.premium)
        return try await client.sendIfServed(request, failingWith: .premium(.unavailable)) ?? .none
    }

    func claim(signedTransaction: String) async throws -> PremiumState {
        let request = APIRequest<PremiumState>.post(AppConfig.API.Paths.premiumApple,
                                                    body: PremiumClaim(signedTransaction: signedTransaction))
        return try await client.send(request, failingWith: .premium(.activationFailed))
    }
}
