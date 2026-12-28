import Foundation

#if DEBUG
/// The bookings of a mock run. The caller's own, as the person who booked: a request waiting with Marta, a confirmed
/// session with Aylin, a session with Marta that ended yesterday and is not reviewed yet, a confirmed session with
/// Marta later on Aylin's Saturday, for which Marta proposed a start an hour later, and a session with Marta six
/// days ago that the caller reviewed and Marta wrote notes and homework on. Other people's sessions with Marta, so
/// her grid shows taken starts. And, when the caller is a coach, their side: two requests waiting (Piotr, who came
/// twice before, and Sara, a new client), a confirmed session with Mia, and one with Felix the week after, for
/// which Felix proposed the evening after it; Piotr's lesson two weeks ago is the finished session nothing is
/// written about yet. Each booking carries its coach's meeting point, as a request takes it; Aylin approved the
/// caller's session with a message. The caller's two finished lessons with Marta and the one she proposed a new
/// time for were taken from the caller's pack with her, and Mia's session from hers with the caller (`+Packs`).
nonisolated extension MockCoachFixtures {
    static let callerPendingBookingID = bookingID(1)
    static let callerUpcomingBookingID = bookingID(2)
    static let callerFinishedBookingID = bookingID(3)
    /// The caller's confirmed session whose coach proposed a new time: the caller answers.
    static let callerNewTimeBookingID = bookingID(4)
    /// The caller's finished session with the coach's notes and homework.
    static let callerNotedBookingID = bookingID(5)
    static let piotrRequestID = bookingID(21)
    static let saraRequestID = bookingID(22)
    static let miaSessionID = bookingID(23)
    /// The caller's finished session as a coach that has no notes yet.
    static let piotrFinishedSessionID = bookingID(24)
    /// The caller's confirmed session as a coach whose client proposed a new time: the caller answers.
    static let felixSessionID = bookingID(26)
    static let martaProposalID = proposalID(1)
    static let felixProposalID = proposalID(2)
    static let callerPendingNote = "First session. I would like to work on my backhand."
    static let piotrRequestNote = "Second session, still the serve"
    static let notesSummary = "We worked on your backhand: turn the shoulders earlier and meet the ball in front of "
        + "your hip. The slice already holds up when the pace goes up."
    static let notesHomework = "Ten minutes of shadow swings a day, and film twenty backhands before we meet again."
    /// What a coach sent with the approval of a seeded booking, by the booking's id: the message that follows the
    /// confirmation in the conversation of the two.
    static let seededInvitations = [callerUpcomingBookingID: aylinInvitation]

    private static let tuesday = 2
    private static let thursday = 4
    private static let saturday = 6
    private static let monday = 1
    /// How long ago a seeded proposal was made, by the side that made it.
    private static let coachProposalAge: TimeInterval = 3 * .hour
    private static let clientProposalAge: TimeInterval = 5 * .hour
    /// How long after a session's end its seeded notes were written.
    private static let notesDelay: TimeInterval = 2 * .hour

    /// Every stored booking, by id; `coaches` are the stored coaches the snapshots are taken from.
    static func bookings(coaches: [String: Coach], now: Date, callerIsCoach: Bool) -> [String: Booking] {
        var all = made(callerSeeds(now: now), with: coaches[martaID], now: now)
            + made([callerUpcomingSeed(now: now)], with: coaches[aylinID], now: now)
            + made(takenAtMartaSeeds(now: now), with: coaches[martaID], now: now)
        if callerIsCoach { all += made(coachSideSeeds(now: now), with: coaches[callerMarker], now: now) }
        return Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
    }

    /// The caller's four bookings with Marta: the request waiting, yesterday's session still to be reviewed, the
    /// reviewed one before it with her notes, and the confirmed one she would rather start an hour later. That
    /// one begins after the session with Aylin on the same Saturday, which so stays the caller's next.
    private static func callerSeeds(now: Date) -> [Seed] {
        [Seed(id: callerPendingBookingID,
              offerID: martaPrivateLessonID,
              client: caller,
              startsAt: next(tuesday, at: 18, after: now),
              note: callerPendingNote),
         Seed(id: callerFinishedBookingID,
              offerID: martaPrivateLessonID,
              client: caller,
              startsAt: daysAgo(1, at: 18, from: now),
              askedDaysAgo: 8,
              approvedDaysAgo: 7,
              packID: callerActivePackID),
         Seed(id: callerNotedBookingID,
              offerID: martaPrivateLessonID,
              client: caller,
              startsAt: daysAgo(6, at: 18, from: now),
              askedDaysAgo: 10,
              approvedDaysAgo: 9,
              notes: SessionNotesDraft(summary: notesSummary, homework: notesHomework),
              isReviewed: true,
              packID: callerActivePackID),
         Seed(id: callerNewTimeBookingID,
              offerID: martaPrivateLessonID,
              client: caller,
              startsAt: next(saturday, at: 12, after: now),
              askedDaysAgo: 5,
              approvedDaysAgo: 4,
              proposal: NewTime(id: martaProposalID, by: .coach, daysLater: 0, hour: 13, age: coachProposalAge),
              packID: callerActivePackID)]
    }

    /// The caller's confirmed session with Aylin.
    private static func callerUpcomingSeed(now: Date) -> Seed {
        Seed(id: callerUpcomingBookingID,
             offerID: aylinRunningFormID,
             client: caller,
             startsAt: next(saturday, at: 9, after: now),
             askedDaysAgo: 3,
             approvedDaysAgo: 2)
    }

    /// Three sessions other people hold with Marta in the coming week, so starts on her grid read as taken.
    private static func takenAtMartaSeeds(now: Date) -> [Seed] {
        [Seed(id: bookingID(11),
              offerID: martaPrivateLessonID,
              client: client("Felix"),
              startsAt: next(monday, at: 17, after: now),
              askedDaysAgo: 4,
              approvedDaysAgo: 3),
         Seed(id: bookingID(12),
              offerID: martaExtendedSessionID,
              client: client("Sara"),
              startsAt: next(thursday, at: 18, after: now),
              askedDaysAgo: 2,
              approvedDaysAgo: 1),
         Seed(id: bookingID(13),
              offerID: martaJuniorLessonID,
              client: client("Piotr"),
              startsAt: next(saturday, at: 10, after: now),
              askedDaysAgo: 1)]
    }

    /// The caller's side as a coach: two requests waiting, a confirmed session, Piotr's two earlier sessions,
    /// which are what "3rd session with you" counts, and Felix's session of the week after next Tuesday's, far
    /// enough ahead to stand outside the week that holds today.
    private static func coachSideSeeds(now: Date) -> [Seed] {
        let piotr = client("Piotr")
        let earlier = [(id: piotrFinishedSessionID, daysAgo: 14), (id: bookingID(25), daysAgo: 28)].map { session in
            Seed(id: session.id,
                 offerID: callerLessonID,
                 client: piotr,
                 startsAt: daysAgo(session.daysAgo, at: 18, from: now),
                 askedDaysAgo: Double(session.daysAgo + 2),
                 approvedDaysAgo: Double(session.daysAgo + 1))
        }
        return earlier + [
            Seed(id: piotrRequestID,
                 offerID: callerLessonID,
                 client: piotr,
                 startsAt: next(tuesday, at: 18, after: now),
                 note: piotrRequestNote),
            Seed(id: saraRequestID,
                 offerID: callerLessonID,
                 client: client("Sara"),
                 startsAt: next(thursday, at: 17, after: now)),
            Seed(id: miaSessionID,
                 offerID: callerLessonID,
                 client: client("Mia"),
                 startsAt: next(saturday, at: 10, after: now),
                 askedDaysAgo: 2,
                 approvedDaysAgo: 1,
                 packID: miaPackID),
            Seed(id: felixSessionID,
                 offerID: callerLessonID,
                 client: client("Felix"),
                 startsAt: next(tuesday, at: 19, after: now, weeksLater: 1),
                 askedDaysAgo: 3,
                 approvedDaysAgo: 2,
                 proposal: NewTime(id: felixProposalID, by: .booker, daysLater: 1, hour: 18, age: clientProposalAge)),
        ]
    }

    /// Who booked: an id and the display name of that moment.
    nonisolated private struct Client {
        let id: String
        let name: String
    }

    /// What a fixture states about a booking besides its coach.
    nonisolated private struct Seed {
        let id: String
        let offerID: String
        let client: Client
        let startsAt: Date
        var note: String?
        /// A request is asked a couple of hours ago unless a fixture says how many days.
        var askedDaysAgo: Double?
        /// How long ago the coach approved it; without it the request is still waiting.
        var approvedDaysAgo: Double?
        /// What the coach wrote once the session was over.
        var notes: SessionNotesDraft?
        /// The person who booked has reviewed the session, so nothing asks them to.
        var isReviewed = false
        /// A new time waiting for the other side's answer.
        var proposal: NewTime?
        /// The pack the session was taken from (`+Packs`).
        var packID: String?
    }

    /// A proposed new time as a fixture states it: who proposed, and the start as a number of days after the
    /// session's own date, at an hour on the coaches' clock.
    nonisolated private struct NewTime {
        let id: String
        let by: BookingRole
        let daysLater: Int
        let hour: Int
        let age: TimeInterval
    }

    private static var caller: Client {
        Client(id: callerMarker, name: AppBranding.Groups.Create.mockOwnerName)
    }

    private static func client(_ name: String) -> Client {
        Client(id: personID(name), name: name)
    }

    /// The bookings the seeds describe with one coach; a missing coach, or an offer the coach does not list, makes none.
    private static func made(_ seeds: [Seed], with coach: Coach?, now: Date) -> [Booking] {
        guard let coach else { return [] }
        return seeds.compactMap { seed in
            guard let offer = coach.offer(id: seed.offerID) else { return nil }
            let request = Booking(id: seed.id,
                                  coach: coach,
                                  bookerId: seed.client.id,
                                  bookerName: seed.client.name,
                                  offer: offer,
                                  startsAt: seed.startsAt,
                                  note: seed.note,
                                  createdAt: seed.askedDaysAgo.map { now - $0 * .day } ?? now - 2 * .hour)
            let answered = seed.approvedDaysAgo.map { request.approving(at: now - $0 * .day) } ?? request
            return dressed(answered, as: seed, now: now)
        }
    }

    /// What a seed says of a booking beyond its request and its approval: the pack it was taken from, the notes
    /// the coach wrote two hours after it ended, the review that was given, the new time that waits for an answer.
    private static func dressed(_ booking: Booking, as seed: Seed, now: Date) -> Booking {
        var session = booking
        if let packID = seed.packID, let size = seededPackSizes[packID] {
            session = session.takenFromPack(id: packID, sessions: size)
        }
        if let notes = seed.notes { session = session.writingNotes(notes, at: booking.endsAt + notesDelay) }
        if seed.isReviewed { session = session.markingReviewed() }
        guard let proposed = seed.proposal else { return session }
        let start = clockTime(proposed.hour, daysAfter: proposed.daysLater, booking.startsAt)
        let length = TimeInterval(booking.offer.minutes) * .minute
        return session.proposing(BookingProposal(id: proposed.id,
                                                 startsAt: start,
                                                 endsAt: start.addingTimeInterval(length),
                                                 by: proposed.by,
                                                 createdAt: now - proposed.age))
    }

    /// A lower-case UUID, the shape of a `clientBookingId`.
    private static func bookingID(_ number: Int) -> String {
        String(format: "b00c1e00-0000-4000-8000-%012d", number)
    }

    /// A lower-case UUID of another stem, the shape of the id the backend gives a proposal.
    private static func proposalID(_ number: Int) -> String {
        String(format: "9e771e00-0000-4000-8000-%012d", number)
    }
}
#endif
