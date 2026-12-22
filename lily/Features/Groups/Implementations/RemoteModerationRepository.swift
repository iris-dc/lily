import Foundation

final class RemoteModerationRepository: ModerationRepository {
    private let client: any APIClient

    init(client: any APIClient) {
        self.client = client
    }

    /// `PHOTO_NOT_FOUND` here is about the reported photo, not an upload: it was taken down before the report arrived.
    func report(_ report: ReportPayload) async throws -> ReportReceipt {
        let request = APIRequest<ReportReceipt>.post(AppConfig.API.Paths.reports, body: report)
        do {
            return try await client.send(request, failingWith: .reportFailed)
        } catch AppError.photo(.notFound) {
            throw AppError.photo(.gone)
        }
    }

    func blocks() async throws -> Set<String> {
        try await blockList(.get(AppConfig.API.Paths.blocks))
    }

    func block(userID: String) async throws -> Set<String> {
        try await blockList(.put(AppConfig.API.Paths.block(userID: userID)))
    }

    private func blockList(_ request: APIRequest<BlockedUsers>) async throws -> Set<String> {
        let answer = try await client.send(request, failingWith: .unknown)
        return Set(answer.blockedUserIds)
    }
}
