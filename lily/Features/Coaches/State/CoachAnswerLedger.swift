import Foundation
import Observation

/// `CoachSideAnswers` for the app's lifetime: the latest answer per booking, each with the count of coach changes
/// its write brought the counter to, so a list read since is known to hold it already. Cleared when the session
/// ends.
@Observable
final class CoachAnswerLedger: CoachSideAnswers, SessionObserver {
    private struct Entry {
        let booking: Booking
        let version: Int
    }

    private var entries: [String: Entry] = [:]
    private let logger: any Logging

    init(logger: any Logging) {
        self.logger = logger
    }

    func answer(to bookingID: String, after version: Int) -> Booking? {
        guard let entry = entries[bookingID], entry.version > version else { return nil }
        return entry.booking
    }

    func keep(_ booking: Booking, at version: Int) {
        entries[booking.id] = Entry(booking: booking, version: version)
        logger.debug(.cache, "Booking \(booking.id) kept as its coach's write answered it; the Coaching pane shows it at once")
    }

    func sessionDidEnd() {
        entries = [:]
        logger.debug(.cache, "Answers kept for the coach's side dropped on sign-out")
    }
}
