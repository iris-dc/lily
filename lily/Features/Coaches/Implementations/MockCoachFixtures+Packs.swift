import Foundation

#if DEBUG
/// The session packs of a mock run. On offer: Marta's private lesson in packs of five and ten, Aylin's running
/// form check in a pack of five, and the caller's own lesson in a pack of five when the caller is a coach, each a
/// little under its sessions one by one. Held by the caller as the person who asked: an approved pack of five
/// private lessons with Marta, from which the two finished lessons and the confirmed one she proposed a new time
/// for were taken (three used, two left), and a request for five running form checks that waits for Aylin. And,
/// when the caller is a coach, their side: Piotr's request for five lessons, which waits for the caller, and
/// Mia's approved pack of five, from which her confirmed session was taken (one used, four left).
nonisolated extension MockCoachFixtures {
    /// The caller's approved pack with Marta.
    static let callerActivePackID = packID(1)
    /// The caller's request that waits for Aylin.
    static let callerPendingPackID = packID(2)
    /// The request that waits for the caller as a coach.
    static let piotrPackRequestID = packID(21)
    /// The approved pack a client holds with the caller as a coach.
    static let miaPackID = packID(22)

    static let martaPrivateLessonPacks = [pack(5, 210), pack(10, 400)]
    static let aylinRunningFormPacks = [pack(5, 135)]
    static let callerLessonPacks = [pack(5, 180)]
    /// How many sessions each pack that a seeded booking was taken from holds.
    static let seededPackSizes = [callerActivePackID: packSize, miaPackID: packSize]

    private static let packSize = 5
    /// How long ago the seeded packs were asked for and approved.
    private static let callerPackAge: TimeInterval = 12 * .day
    private static let miaPackAge: TimeInterval = 6 * .day
    private static let approvalDelay: TimeInterval = .day
    /// Inside the day the cap on pack requests counts: the caller starts with one of the day's requests made.
    private static let callerRequestAge: TimeInterval = 3 * .hour
    private static let piotrRequestAge: TimeInterval = 4 * .hour

    /// Every stored pack, by id; `coaches` are the stored coaches the snapshots are taken from. What a pack has
    /// used is not stored: the mock counts it from the bookings, as the backend does.
    static func packs(coaches: [String: Coach], now: Date, callerIsCoach: Bool) -> [String: SessionPack] {
        let seeds = callerSeeds + (callerIsCoach ? coachSideSeeds : [])
        let all = seeds.compactMap { made($0, coaches: coaches, now: now) }
        return Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
    }

    /// The caller's own, as the person who asked: the approved pack with Marta and the request with Aylin.
    private static var callerSeeds: [PackSeed] {
        [PackSeed(id: callerActivePackID,
                  coachID: martaID,
                  offerID: martaPrivateLessonID,
                  age: callerPackAge,
                  isApproved: true),
         PackSeed(id: callerPendingPackID, coachID: aylinID, offerID: aylinRunningFormID, age: callerRequestAge)]
    }

    /// The caller's side as a coach: Piotr's request and Mia's approved pack.
    private static var coachSideSeeds: [PackSeed] {
        [PackSeed(id: piotrPackRequestID,
                  coachID: callerMarker,
                  offerID: callerLessonID,
                  age: piotrRequestAge,
                  client: "Piotr"),
         PackSeed(id: miaPackID,
                  coachID: callerMarker,
                  offerID: callerLessonID,
                  age: miaPackAge,
                  isApproved: true,
                  client: "Mia")]
    }

    /// What a fixture states about a pack: whose offer, how long ago it was asked for, whether the coach approved
    /// it a day later, and who asked (the caller unless a client is named).
    nonisolated private struct PackSeed {
        let id: String
        let coachID: String
        let offerID: String
        let age: TimeInterval
        var isApproved = false
        var client: String?
    }

    /// The pack a seed describes: the offer's pack of five as the coach lists it. A missing coach, an offer the
    /// coach does not list or one without such a pack makes none.
    private static func made(_ seed: PackSeed, coaches: [String: Coach], now: Date) -> SessionPack? {
        guard let coach = coaches[seed.coachID], let offer = coach.offer(id: seed.offerID),
              let listed = offer.listedPacks.first(where: { $0.sessions == packSize }) else {
            return nil
        }
        let asked = now - seed.age
        let request = SessionPack(id: seed.id,
                                  coach: coach,
                                  bookerId: seed.client.map(personID) ?? callerMarker,
                                  bookerName: seed.client ?? AppBranding.Groups.Create.mockOwnerName,
                                  offer: offer,
                                  pack: listed,
                                  createdAt: asked)
        return seed.isApproved ? request.approving(at: asked + approvalDelay) : request
    }

    private static func pack(_ sessions: Int, _ euros: Decimal) -> OfferPack {
        OfferPack(sessions: sessions, price: Price(amount: euros, currencyCode: currencyCode))
    }

    /// A lower-case UUID of a stem of its own, the shape of a `clientPackId`.
    private static func packID(_ number: Int) -> String {
        String(format: "9ac4e700-0000-4000-8000-%012d", number)
    }
}
#endif
