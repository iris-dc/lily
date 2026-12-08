import Foundation

/// `BookingNoticeOpening` over the shell's navigation. A notice says a booking moved, so everything of coaches is
/// marked stale first and the pane landed on reads again. A coach's notice needs the Coaching pane, which is
/// offered only once the caller's own coach is known, so that is settled before the landing: a coach the store
/// holds is read only when stale, and an answer of "no coach", which the notice contradicts, is asked for again;
/// someone who then still is no coach lands on My sessions, the pane everyone has. In a build without the Coaches
/// tab a notice opens nothing: every way to one ends here, so none can select a tab that is not there.
final class BookingNoticeOpener: BookingNoticeOpening {
    private let coach: any CoachProfileStore
    private let changes: ChangeTracker
    private let navigation: AppNavigation
    private let logger: any Logging

    init(coach: any CoachProfileStore, changes: ChangeTracker, navigation: AppNavigation, logger: any Logging) {
        self.coach = coach
        self.changes = changes
        self.navigation = navigation
        self.logger = logger
    }

    func open(for role: BookingRole, bookingID: String, from source: String) async {
        guard navigation.shows(.coaches) else {
            logger.warning(.coaches, "Booking \(bookingID) not opened from \(source): coaches are switched off in this build")
            return
        }
        changes.recordChange()
        var segment = CoachesSegment.mySessions
        if role == .coach {
            if coach.isCoach {
                await coach.loadIfStale()
            } else {
                await coach.reload()
            }
            if coach.isCoach {
                segment = .coaching
            } else {
                logger.warning(.coaches, "Booking \(bookingID) was announced to a coach, but the caller is none")
            }
        }
        navigation.showCoaches(segment)
        logger.info(.coaches, "Booking \(bookingID) opened from \(source) on \(segment)")
    }
}
