import Foundation

final class RemotePremiumRepository: PremiumRepository {
    private let client: any APIClient

    init(client: any APIClient) {
        self.client = client
    }

    /// A backend that does not serve the route has no answer for the caller: the state stays unknown, so
    /// nothing is offered that it could not activate.
    func state() async throws -> PremiumState {
        let request = APIRequest<PremiumState>.get(AppConfig.API.Paths.premium)
        guard let state = try await client.sendIfServed(request, failingWith: .premium(.unavailable)) else {
            throw AppError.premium(.unavailable)
        }
        return state
    }

    func claim(signedTransaction: String) async throws -> PremiumState {
        let request = APIRequest<PremiumState>.post(AppConfig.API.Paths.premiumApple,
                                                    body: PremiumClaim(signedTransaction: signedTransaction))
        return try await client.send(request, failingWith: .premium(.activationFailed))
    }
}
