import Foundation

/// Photos over a session of its own: no cookies, no credentials and no URL cache (the disk cache keeps the
/// bytes), since the addresses are public and name another host than the API's.
struct URLSessionPhotoFetcher: PhotoFetching {
    private let session: URLSession

    init(session: URLSession = URLSessionPhotoFetcher.makeSession()) {
        self.session = session
    }

    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.timeoutIntervalForRequest = AppConfig.Media.downloadTimeout
        return URLSession(configuration: configuration)
    }

    func bytes(at address: URL) async throws -> Data {
        let (data, response) = try await session.data(from: address)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        guard AppConfig.API.successStatuses.contains(http.statusCode) else { throw PhotoFetchRefusal(status: http.statusCode) }
        return data
    }
}
