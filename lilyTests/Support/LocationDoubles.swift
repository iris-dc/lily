import Foundation
import Synchronization
@testable import lily

/// Scripted location updates: yields the given fixes, then stays open like CoreLocation until cancelled, finishes
/// cleanly with `finishes`, or fails with `error`. Records whether the consumer tore the stream down.
final class FakeLocationUpdateSource: LocationUpdateSource, Sendable {
    private let fixes: [LocationFix]
    private let error: (any Error)?
    private let finishes: Bool
    private let terminated = Mutex(false)

    var wasTerminated: Bool { terminated.withLock { $0 } }

    init(fixes: [LocationFix] = [], error: (any Error)? = nil, finishes: Bool = false) {
        self.fixes = fixes
        self.error = error
        self.finishes = finishes
    }

    func updates() -> AsyncThrowingStream<LocationFix, any Error> {
        AsyncThrowingStream { continuation in
            fixes.forEach { continuation.yield($0) }
            if let error {
                continuation.finish(throwing: error)
            } else if finishes {
                continuation.finish()
            }
            continuation.onTermination = { [self] _ in terminated.withLock { $0 = true } }
        }
    }
}

/// Counts requests and, while `holdsRequests`, parks `currentLocation()` until `releaseRequests()`, to test coalescing
/// of concurrent callers. Observes cancellation like the real stream, so a test can tell a shared request that outlived
/// a caller's cancellation from one cancelled with it.
@MainActor
final class FakeLocationService: LocationService, HoldsRequests {
    var result: Coordinate?
    let hold = RequestHold()
    private(set) var callCount = 0
    /// Requests whose task was cancelled by the time they were released; they answer `nil` like a cancelled stream.
    private(set) var cancelledCount = 0

    func currentLocation() async -> Coordinate? {
        callCount += 1
        await hold.wait()
        if Task.isCancelled {
            cancelledCount += 1
            return nil
        }
        return result
    }
}

/// Scriptable `GeocodingService`: forward answers `coordinateResult` (or throws `coordinateError`), reverse
/// `nameResult`, the locality `localityResult` (or throws `localityError`), suggestions `suggestionsResult`;
/// every request and the bias it carried is recorded.
@MainActor
final class FakeGeocodingService: GeocodingService {
    var coordinateResult: Coordinate?
    var coordinateError: (any Error)?
    var nameResult: String?
    var localityResult: String?
    var localityError: (any Error)?
    var suggestionsResult: [PlaceSuggestion] = []
    private(set) var geocodedNames: [String] = []
    private(set) var geocodedBiases: [Coordinate?] = []
    private(set) var reversedCoordinates: [Coordinate] = []
    /// The spots whose locality was asked for, in order.
    private(set) var localityCoordinates: [Coordinate] = []
    /// Called while a locality is being asked for, for what happens on the screen meanwhile.
    var whileLocalityIsAsked: (() async -> Void)?
    private(set) var suggestionQueries: [String] = []
    private(set) var suggestionBiases: [Coordinate?] = []

    func suggestions(for query: String, near bias: Coordinate?) async -> [PlaceSuggestion] {
        suggestionQueries.append(query)
        suggestionBiases.append(bias)
        return suggestionsResult
    }

    func coordinate(for name: String, near bias: Coordinate?) async throws -> Coordinate? {
        geocodedNames.append(name)
        geocodedBiases.append(bias)
        if let coordinateError { throw coordinateError }
        return coordinateResult
    }

    func placeName(for coordinate: Coordinate) async -> String? {
        reversedCoordinates.append(coordinate)
        return nameResult
    }

    func localityName(for coordinate: Coordinate) async throws -> String? {
        localityCoordinates.append(coordinate)
        await whileLocalityIsAsked?()
        if let localityError { throw localityError }
        return localityResult
    }
}
