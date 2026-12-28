import Foundation

/// Body the backend sends with every non-2xx response it produces itself (a 401 from the framework has none).
nonisolated struct APIErrorBody: Decodable, Equatable, Sendable {
    let code: String
    let message: String
}

/// Failures of a backend call other than transport ones, which stay `URLError`.
nonisolated enum APIError: Error, Equatable, Sendable {
    /// `retryAfter` is the `Retry-After` header in seconds, when the response carried one (a 429 does).
    case http(status: Int, body: APIErrorBody?, retryAfter: TimeInterval? = nil)
    case notHTTPResponse
    case decodingFailed
}

nonisolated extension APIError {
    /// The backend refused the request for its token, or for the lack of one.
    var isUnauthorized: Bool {
        guard case .http(let status, _, _) = self else { return false }
        return status == AppConfig.API.unauthorizedStatus
    }

    /// The seconds a `Retry-After` header names: whole, not negative and no more than `AppConfig.Waits.longest`.
    /// Anything else (an HTTP date, a fraction, a sign, a list, an exponent, `inf`, a run of digits no wait can be)
    /// is read as no header, so nothing a server or a proxy in front of it writes there reaches the arithmetic
    /// behind a wait or a popup.
    static func retryAfterSeconds(_ header: String?) -> TimeInterval? {
        guard let digits = header?.trimmingCharacters(in: .whitespaces), !digits.isEmpty,
              digits.allSatisfy({ ("0"..."9").contains($0) }), let seconds = Int(digits),
              TimeInterval(seconds) <= AppConfig.Waits.longest else {
            return nil
        }
        return TimeInterval(seconds)
    }
}
