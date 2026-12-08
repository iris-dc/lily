import Foundation

/// The bookings of a mock run. The caller's own, as the person who booked: a request waiting with Marta, a confirmed
/// session with Aylin and a session with Marta that ended yesterday and is not reviewed yet. Other people's sessions
/// with Marta, so her grid shows taken starts. And, when the caller is a coach, their side: two requests waiting
/// (Piotr, who came twice before, and Sara, a new client) and a confirmed session with Mia.
nonisolated extension MockCoachFixtures {
    static let callerPendingBookingID = bookingID(1)
    static let callerUpcomingBookingID = bookingID(2)
    static let callerFinishedBookingID = bookingID(3)
    static let piotrRequestID = bookingID(21)
    static let saraRequestID = bookingID(22)
    static let miaSessionID = bookingID(23)
    static let callerPendingNote = "First session. I would like to work on my backhand."
    static let piotrRequestNote = "Second session, still the serve"

    private static let tuesday = 2
    private static let thursday = 4
    private static let saturday = 6
    private static let monday = 1

    /// Every stored booking, by id; `coaches` are the stored coaches the snapshots are taken from.
    static func bookings(coaches: [String: Coach], now: Date, callerIsCoach: Bool) -> [String: Booking] {
        var all = made(callerSeeds(now: now), with: coaches[martaID], now: now)
            + made([callerUpcomingSeed(now: now)], with: coaches[aylinID], now: now)
            + made(takenAtMartaSeeds(now: now), with: coaches[martaID], now: now)
        if callerIsCoach { all += made(coachSideSeeds(now: now), with: coaches[callerMarker], now: now) }
        return Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
    }

    /// The caller's two bookings with Marta: the request waiting, and yesterday's session still to be reviewed.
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
              approvedDaysAgo: 7)]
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

    /// The caller's side as a coach: two requests waiting, a confirmed session, and Piotr's two earlier sessions,
    /// which are what "3rd session with you" counts.
    private static func coachSideSeeds(now: Date) -> [Seed] {
        let piotr = client("Piotr")
        let earlier = [(id: bookingID(24), daysAgo: 14), (id: bookingID(25), daysAgo: 28)].map { session in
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
                 approvedDaysAgo: 1),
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
            return seed.approvedDaysAgo.map { request.approving(at: now - $0 * .day) } ?? request
        }
    }

    /// A lower-case UUID, the shape of a `clientBookingId`.
    private static func bookingID(_ number: Int) -> String {
        String(format: "b00c1e00-0000-4000-8000-%012d", number)
    }
}
