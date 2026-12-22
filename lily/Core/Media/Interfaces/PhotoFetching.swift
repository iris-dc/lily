import Foundation

/// Why a photo's bytes were not had: the status the address answered with. Says nothing of the address.
nonisolated struct PhotoFetchRefusal: Error, Equatable, LocalizedError {
    let status: Int

    var errorDescription: String? { "status \(status)" }
}

/// Downloads a photo's bytes from its address.
protocol PhotoFetching {
    /// The bytes, or a throw: an answer that is no 2xx, or no answer.
    func bytes(at address: URL) async throws -> Data
}
