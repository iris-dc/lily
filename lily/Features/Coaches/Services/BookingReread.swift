import Foundation

/// One booking read again for a list that holds it (`GET /api/bookings/{id}`), before a word is written on a
/// copy from before the app's last return. Read aloud: a failure is reported, since the caller's tap comes to
/// nothing because of it. An answer for a caller who left meanwhile is nobody's.
struct BookingReread {
    enum Answer: Equatable {
        case fresh(Booking)
        /// The backend no longer has the booking for the caller.
        case gone
        /// No answer to go by: the read failed, which was reported, or the caller left.
        case unanswered
    }

    let repository: any BookingRepository
    let identity: any IdentityProvider
    let errorCenter: ErrorCenter
    let logger: any Logging

    func read(_ bookingID: String) async -> Answer {
        guard let userID = identity.currentUserID else { return .unanswered }
        do {
            let fresh = try await repository.booking(id: bookingID)
            guard isStill(userID) else { return .unanswered }
            logger.info(.coaches, "Read booking \(bookingID) again for the word on it")
            return .fresh(fresh)
        } catch AppError.bookingNotFound {
            guard isStill(userID) else { return .unanswered }
            logger.warning(.coaches, "Booking \(bookingID) is gone; its list drops it")
            return .gone
        } catch {
            guard !AppError.isCancellation(error), isStill(userID) else { return .unanswered }
            logger.error(.coaches, "Reading booking \(bookingID) again failed: \(error)")
            errorCenter.report(error)
            return .unanswered
        }
    }

    private func isStill(_ userID: String) -> Bool {
        identity.isStillCaller(userID, orDrop: "Booking read again", logger: logger)
    }
}
