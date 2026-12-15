import Foundation
import Observation

/// `SessionHistoryReading` over what the coaches feature already keeps. The sessions the caller took are the
/// bookings store's, the one source of them, read as they stand, so that list is never asked for a second time.
/// The sessions they gave have no store (the Coaching pane keeps its own list), so they are read here with each
/// load, and only for a caller the own-coach store says is a coach. A list that has never answered for the caller
/// is unread, not empty: its failed read is thrown for the screen to tell, and the load after it is the screen's
/// retry, which asks again at once. Both stores are read quietly and a failure thrown here is taken from the
/// store that kept it, so it is told once, by the screen, and by no later read of that store. A session's page
/// stands on the Coaches tab's stack: a row leads there the way a notice about the booking does,
/// which lowers the profile sheet on its way. A row is no news about its booking, so the coaches' lists are left
/// as they are, and it hands its booking on: the page opens on what the row showed, also for a session the
/// caller gave, which no store holds.
@Observable
final class SessionHistoryReader: SessionHistoryReading {
    /// The caller's bookings as a coach, as last read; none for someone who is no coach.
    private var given: [Booking] = []

    private let bookings: any BookingsStore
    private let coach: any CoachProfileStore
    private let repository: any BookingRepository
    private let opener: any BookingNoticeOpening
    private let logger: any Logging

    init(bookings: any BookingsStore,
         coach: any CoachProfileStore,
         repository: any BookingRepository,
         opener: any BookingNoticeOpening,
         logger: any Logging) {
        self.bookings = bookings
        self.coach = coach
        self.repository = repository
        self.opener = opener
        self.logger = logger
    }

    func sessions(now: Date) -> [ActivitySession] {
        ActivitySession.history(taken: bookings.bookings, given: given, now: now)
    }

    func load() async throws {
        async let taken = unreadTaken()
        async let coached = readGiven()
        // Both are awaited before either failure is thrown, so what one read brought is kept when the other failed.
        let unread = await taken
        given = try await coached
        if let unread { throw unread }
    }

    func open(_ session: ActivitySession) async {
        await opener.openRow(of: session.booking, as: session.role, from: "Activity")
    }

    /// Reads the caller's own bookings by their store's rules, quietly: beside a list that answered before, a
    /// failed read is not this screen's news. With none ever loaded there is no list to show, and the failure
    /// is this screen's to tell: it is answered here. A list left unread by a failed read is asked for again
    /// whatever the store's wait after a failure says: the screen shows nothing without it, and its retry
    /// must not answer from the failure it is retrying.
    private func unreadTaken() async -> AppError? {
        if bookings.loadFailed, !bookings.hasLoaded {
            logger.debug(.coaches, "Activity asks for the caller's bookings again: their last read failed and none ever loaded")
            await bookings.reload(quietly: true)
        } else {
            await bookings.loadIfStale(quietly: true)
        }
        guard bookings.loadFailed, !bookings.hasLoaded else { return nil }
        // The screen tells this one: the store keeps it for no later reader.
        bookings.takeUntoldFailure()
        logger.warning(.coaches, "Activity has no bookings of the caller to show: their read failed and none ever loaded")
        return AppError.bookingsUnavailable
    }

    /// The caller's bookings as a coach; none, and no request, for someone who is no coach. Whether the caller is
    /// one is the own-coach store's word, which is asked for only while the store has no answer of this session:
    /// a history is no reason to read the caller's coach again. "No coach" is the backend's answer or a guest's;
    /// a store that never got one cannot say that nothing was given.
    private func readGiven() async throws -> [Booking] {
        await readOwnCoachIfUnanswered()
        guard coach.isCoach else {
            guard coach.loadFailed, !coach.hasLoaded else { return [] }
            coach.takeUntoldFailure()
            logger.warning(.coaches, "Activity cannot tell whether the caller is a coach: the read of their coach failed")
            throw AppError.bookingsUnavailable
        }
        do {
            let loaded = try await repository.bookings(as: .coach)
            logger.info(.coaches, "Activity loaded \(loaded.count) bookings of the caller as a coach")
            return loaded
        } catch AppError.coachNotFound {
            // The store said coach and the backend says otherwise: nothing was given, and the store settles it.
            logger.warning(.coaches, "Activity found no coach behind the caller; reading the own coach again")
            await coach.reload()
            return []
        } catch {
            // Thrown for the screen to tell: a failed read of the own coach behind it is the same news.
            if !AppError.isCancellation(error) { coach.takeUntoldFailure() }
            throw error
        }
    }

    /// Asks the own-coach store while it has no answer of this session, quietly: what a failure means here is
    /// thrown for the screen to tell, and the store's own popup before it would tell it twice. After a failed
    /// read the store is asked again at once, as the bookings are.
    private func readOwnCoachIfUnanswered() async {
        guard !coach.hasLoaded else { return }
        if coach.loadFailed {
            logger.debug(.coaches, "Activity asks for the caller's coach again: the last read failed")
            await coach.reload(quietly: true)
        } else {
            await coach.loadIfStale(quietly: true)
        }
    }
}
