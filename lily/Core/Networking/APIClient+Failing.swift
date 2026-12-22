import Foundation

extension APIClient {
    /// `send` for callers that show failures: known backend codes map to their `AppError`, transport failures to
    /// `.network`, everything else to `fallback`. Cancellation passes through unchanged so screens can stay quiet.
    func send<Response: Decodable>(_ request: APIRequest<Response>, failingWith fallback: AppError) async throws -> Response {
        do {
            return try await send(request)
        } catch let error as APIError {
            throw error.appError(fallback: fallback)
        } catch let error as URLError where error.code != .cancelled {
            throw AppError.network
        }
    }

    /// The same for a read of a route an older backend may not have: `nil` where the backend does not serve the
    /// path, which the caller reads as nothing there; every other failure is mapped as `send(_:failingWith:)`
    /// maps it.
    func sendIfServed<Response: Decodable>(_ request: APIRequest<Response>,
                                           failingWith fallback: AppError) async throws -> Response? {
        do {
            return try await send(request)
        } catch let error as APIError where error.saysTheRouteIsMissing {
            return nil
        } catch let error as APIError {
            throw error.appError(fallback: fallback)
        } catch let error as URLError where error.code != .cancelled {
            throw AppError.network
        }
    }
}
