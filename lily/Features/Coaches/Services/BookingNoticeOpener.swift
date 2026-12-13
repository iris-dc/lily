import Foundation

/// `BookingNoticeOpening` and `PackNoticeOpening` over the shell's navigation: one way to the pane, two
/// landings. A notice says a booking or a pack moved, so everything of coaches is marked stale first and the
/// pane landed on reads again; a card that stands in a conversation is no news and marks nothing, and a
/// session's page reads its booking as it opens. A coach's notice needs the Coaching pane, which is offered only
/// once the caller's own coach is known, so that is settled before the landing: a coach the store holds is read
/// only when stale, and an answer of "no coach", which the notice contradicts, is asked for again; someone who
/// then still is no coach lands on My sessions, the pane everyone has (`pane(for:)`, which a pack's card reads
/// for what it says of its tap). The session a booking's notice is about is the one page over that pane, on the
/// tab's path, so Back leads to the pane its side reads; the pane and the page are one landing
/// (`AppNavigation.showCoaches(_:pushing:)`), so the stack that takes the place of one with pages builds the
/// session alone, and a session that already stands there comes forward. A pack has no page of its own: its
/// notice lands on the pane's root (`AppNavigation.showCoaches(_:)`), whatever was pushed on the tab. In a build
/// without the Coaches tab a notice opens nothing: every way to one ends here, so none can select a tab that is
/// not there.
final class BookingNoticeOpener: BookingNoticeOpening, PackNoticeOpening {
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

    func open(for role: BookingRole, bookingID: String, from source: String, tellingTheLists: Bool) async {
        await land("Booking \(bookingID)", for: role, from: source, tellingTheLists: tellingTheLists) { pane in
            // The side the notice named: the page takes the booking's own word for it once that is read.
            navigation.showCoaches(pane, pushing: SessionDestination(bookingID: bookingID, role: role))
        }
    }

    func open(for role: BookingRole, packID: String, from source: String, tellingTheLists: Bool) async {
        await land("Pack \(packID)", for: role, from: source, tellingTheLists: tellingTheLists) { pane in
            navigation.showCoaches(pane)
        }
    }

    func pane(for role: BookingRole) -> CoachesSegment {
        role.noticePane(callerIsCoach: coach.isCoach)
    }

    /// Settles the pane for `role` and hands it to `landing`; `subject` names the booking or the pack in the log.
    private func land(_ subject: String,
                      for role: BookingRole,
                      from source: String,
                      tellingTheLists: Bool,
                      landing: (CoachesSegment) -> Void) async {
        guard navigation.shows(.coaches) else {
            logger.warning(.coaches, "\(subject) not opened from \(source): coaches are switched off in this build")
            return
        }
        if tellingTheLists { changes.recordChange() }
        if role == .coach {
            await settleCoach()
            if !coach.isCoach {
                logger.warning(.coaches, "\(subject) was announced to a coach, but the caller is none")
            }
        }
        let settled = pane(for: role)
        landing(settled)
        logger.info(.coaches, "\(subject) opened from \(source) on \(settled)")
    }

    /// Whether the caller is a coach, as the backend has it: read when stale for a coach the store holds, asked
    /// again for an answer of "no coach".
    private func settleCoach() async {
        if coach.isCoach {
            await coach.loadIfStale()
        } else {
            await coach.reload()
        }
    }
}
