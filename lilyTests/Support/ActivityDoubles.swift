import Foundation
import Observation
@testable import lily

/// A `SessionHistoryReading` a test scripts: the sessions it lists, a load that throws, and what it was asked to
/// read and to open.
@MainActor
@Observable
final class FakeSessionHistory: SessionHistoryReading {
    var listed: [ActivitySession] = []
    /// Thrown by `load()` when set, as a failed read of the sessions the caller gave.
    var loadError: (any Error)?
    private(set) var loadCount = 0
    private(set) var opened: [ActivitySession] = []
    /// The moments the sessions were asked for, in order.
    @ObservationIgnored private(set) var momentsAsked: [Date] = []

    func sessions(now: Date) -> [ActivitySession] {
        momentsAsked.append(now)
        return listed
    }

    func load() async throws {
        loadCount += 1
        if let loadError { throw loadError }
    }

    func open(_ session: ActivitySession) async {
        opened.append(session)
    }
}

extension ActivitySession {
    /// A confirmed session with the fixture coach that ended an hour after `startsAt`, on the side `role` names.
    static func fixture(id: String = "b00c1e00-0000-4000-8000-000000000001",
                        role: BookingRole = .booker,
                        startsAt: Date = Date(timeIntervalSince1970: 1_800_000_000)) -> ActivitySession {
        ActivitySession(booking: Booking.fixture(id: id, startsAt: startsAt).approving(at: startsAt - .day), role: role)
    }
}
