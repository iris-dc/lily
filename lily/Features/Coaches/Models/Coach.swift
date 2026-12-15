import Foundation

/// Decodes the backend's `Coach` directly: same keys, same optionality. A coach is a user who offers sessions; the id
/// is the user's. The place travels flat (`locationName`, `latitude`, `longitude`), unlike an event's nested location:
/// the spot is always there and is what a coach is found by, the venue's name only when the coach works at one.
/// The mutating copies are what the mock repository stores and answers; the backend builds the same shapes.
nonisolated struct Coach: Identifiable, Hashable, Codable, Sendable {
    private(set) var id: String
    /// A snapshot of the coach's display name; the placeholder when `deleted`.
    let displayName: String
    /// The coach's account was deleted (the deletion contract's tombstone). Absent unless true.
    let deleted: Bool?
    let headline: String
    /// A coach who wrote nothing has an empty about; a missing key reads the same.
    let about: String
    let types: [EventType]
    /// The venue the coach works at, by name; absent for a coach who agrees a place with each client, whose spot
    /// is then the centre of the area they work in.
    let locationName: String?
    let latitude: Double
    let longitude: Double
    /// Where exactly the coach meets people at their venue ("Clubhouse door, court 3"); absent when none is set,
    /// and never there without a venue.
    let meetingPoint: String?
    /// IANA id of the zone the coach's hours are local to, such as `Europe/Berlin`.
    let timeZone: String
    let offers: [CoachOffer]
    private(set) var rating: CoachRating
    /// Approved bookings that were not cancelled.
    private(set) var sessionCount: Int
    /// `false` while the coach paused: absent from the list, no free slots, still readable by id.
    let listed: Bool
    /// ISO weekdays (Monday 1) with general hours, for the "Available on" filter.
    let availableDays: [Int]
    /// The first free start of the shortest offer within the booking horizon; absent when there is none.
    private(set) var nextFreeAt: Date?
    /// The general availability; only on the caller's own coach (`GET` and `PUT /api/me/coach`).
    private(set) var weeklyHours: [WeeklyHours]?
    /// The text the coach usually sends with an approval; only on the caller's own coach, and absent when none
    /// is kept.
    private(set) var invitationText: String?
    let createdAt: Date

    init(id: String,
         displayName: String,
         deleted: Bool? = nil,
         headline: String,
         about: String = "",
         types: [EventType],
         venueName: String? = nil,
         coordinate: Coordinate,
         meetingPoint: String? = nil,
         timeZone: String,
         offers: [CoachOffer],
         rating: CoachRating = .none,
         sessionCount: Int = 0,
         listed: Bool = true,
         availableDays: [Int] = [],
         nextFreeAt: Date? = nil,
         weeklyHours: [WeeklyHours]? = nil,
         invitationText: String? = nil,
         createdAt: Date) {
        self.id = id
        self.displayName = displayName
        self.deleted = deleted
        self.headline = headline
        self.about = about
        self.types = types
        locationName = venueName
        latitude = coordinate.latitude
        longitude = coordinate.longitude
        self.meetingPoint = meetingPoint
        self.timeZone = timeZone
        self.offers = offers
        self.rating = rating
        self.sessionCount = sessionCount
        self.listed = listed
        self.availableDays = availableDays
        self.nextFreeAt = nextFreeAt
        self.weeklyHours = weeklyHours
        self.invitationText = invitationText
        self.createdAt = createdAt
    }

    private enum CodingKeys: String, CodingKey {
        case id, displayName, deleted, headline, about, types, locationName, latitude, longitude, meetingPoint, timeZone,
             offers, rating, sessionCount, listed, availableDays, nextFreeAt, weeklyHours, invitationText, createdAt
    }

    /// Hand-written only to read a missing `about` as empty: the save may leave it out, and a coach who wrote nothing
    /// about themselves must not fail the whole list. A coach without a venue carries no `locationName`.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        displayName = try container.decode(String.self, forKey: .displayName)
        deleted = try container.decodeIfPresent(Bool.self, forKey: .deleted)
        headline = try container.decode(String.self, forKey: .headline)
        about = try container.decodeIfPresent(String.self, forKey: .about) ?? ""
        types = try container.decode([EventType].self, forKey: .types)
        locationName = try container.decodeIfPresent(String.self, forKey: .locationName)
        latitude = try container.decode(Double.self, forKey: .latitude)
        longitude = try container.decode(Double.self, forKey: .longitude)
        meetingPoint = try container.decodeIfPresent(String.self, forKey: .meetingPoint)
        timeZone = try container.decode(String.self, forKey: .timeZone)
        offers = try container.decode([CoachOffer].self, forKey: .offers)
        rating = try container.decode(CoachRating.self, forKey: .rating)
        sessionCount = try container.decode(Int.self, forKey: .sessionCount)
        listed = try container.decode(Bool.self, forKey: .listed)
        availableDays = try container.decode([Int].self, forKey: .availableDays)
        nextFreeAt = try container.decodeIfPresent(Date.self, forKey: .nextFreeAt)
        weeklyHours = try container.decodeIfPresent([WeeklyHours].self, forKey: .weeklyHours)
        invitationText = try container.decodeIfPresent(String.self, forKey: .invitationText)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
    }

    var isDeleted: Bool { deleted ?? false }
    var coordinate: Coordinate { Coordinate(latitude: latitude, longitude: longitude) }
    /// The zone the hours are local to; a name this device does not know reads as GMT, and the instants still hold.
    var zone: TimeZone { TimeZone(identifier: timeZone) ?? .gmt }
    /// Nobody reviewed the coach yet: the card says "New" where the stars would be.
    var isNew: Bool { !rating.hasReviews }
    /// The offer the card's "from €45" names: the lowest price, a free offer counting as nothing.
    var cheapestOffer: CoachOffer? { offers.min { $0.priceAmount < $1.priceAmount } }
    /// The offer `nextFreeAt` is computed for.
    var shortestOffer: CoachOffer? { offers.min { $0.minutes < $1.minutes } }

    func offer(id: String) -> CoachOffer? {
        offers.first { $0.id == id }
    }

    /// Meters from `origin` to the coach's spot, the venue's or the centre of their area, by the cards' one
    /// distance rule; `nil` while the user's position is unknown.
    func distance(from origin: Coordinate?) -> Measurement<UnitLength>? {
        coordinate.distance(from: origin)
    }

    func isCoached(by userID: String?) -> Bool {
        userID != nil && id == userID
    }

    /// The coach as one reader gets it: `nextFreeAt` as it stands for them, the general hours for the owner alone.
    func read(nextFreeAt: Date?, includingHours: Bool) -> Coach {
        var copy = self
        copy.nextFreeAt = nextFreeAt
        if !includingHours { copy.weeklyHours = nil }
        return copy
    }

    /// The mock stores the caller as a marker; on the way out the marker reads as the signed-in user.
    func replacingUser(_ marker: String, with userID: String?) -> Coach {
        guard let userID, id == marker else { return self }
        var copy = self
        copy.id = userID
        return copy
    }

    func rated(_ rating: CoachRating) -> Coach {
        var copy = self
        copy.rating = rating
        return copy
    }

    /// After an approval (one more) or the cancel of an approved session (one fewer); never below none.
    func countingSessions(_ delta: Int) -> Coach {
        var copy = self
        copy.sessionCount = max(sessionCount + delta, 0)
        return copy
    }

    /// The coach with `text` as the usual invitation, or with none: it has a route of its own, apart from the
    /// save.
    func settingInvitationText(_ text: String?) -> Coach {
        var copy = self
        copy.invitationText = text
        return copy
    }

    /// The owner's save: everything a coach may set is the draft's, a blank venue being none, a meeting point
    /// kept only with a venue and the spot as a save keeps it (`CoachDraft.storedSpot`); the rating, the count,
    /// the creation and the usual invitation stay, and the name is the account's as it stands at the save
    /// (`name`), or stays where none is given.
    func saving(_ draft: CoachDraft, at coordinate: Coordinate, named name: String? = nil) -> Coach {
        Coach(id: id,
              displayName: name ?? displayName,
              deleted: deleted,
              headline: draft.trimmedHeadline,
              about: draft.about.trimmed,
              types: draft.types,
              venueName: draft.trimmedVenueName,
              coordinate: draft.storedSpot(coordinate),
              meetingPoint: draft.trimmedMeetingPoint,
              timeZone: draft.timeZone,
              offers: draft.trimmedOffers,
              rating: rating,
              sessionCount: sessionCount,
              listed: draft.listed,
              availableDays: draft.weeklyHours.availableDays,
              weeklyHours: draft.weeklyHours,
              invitationText: invitationText,
              createdAt: createdAt)
    }
}

/// One kind of session a coach sells: a name, a length and a price paid on the spot. The id is a lower-case UUID the
/// coach's device chose, kept across edits, so a booking's snapshot and the schedule page can name the offer.
nonisolated struct CoachOffer: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let name: String
    let minutes: Int
    /// Absent means free; a price keeps its own currency, as an event's.
    let price: Price?
    /// Several sessions at one price, as the coach lists them; absent when there are none.
    let packs: [OfferPack]?

    /// An offer without packs carries no key for them, so it is sent as it was before there were any.
    init(id: String = CoachOffer.newID(), name: String, minutes: Int, price: Price? = nil, packs: [OfferPack]? = nil) {
        self.id = id
        self.name = name
        self.minutes = minutes
        self.price = price
        self.packs = packs.flatMap { $0.isEmpty ? nil : $0 }
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, minutes, price, packs
    }

    /// Hand-written only to read an empty list of packs as none, so an offer equals itself as it is sent.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(id: try container.decode(String.self, forKey: .id),
                  name: try container.decode(String.self, forKey: .name),
                  minutes: try container.decode(Int.self, forKey: .minutes),
                  price: try container.decodeIfPresent(Price.self, forKey: .price),
                  packs: try container.decodeIfPresent([OfferPack].self, forKey: .packs))
    }

    var isFree: Bool { price?.isFree ?? true }
    /// The amount the cheapest-offer rule compares; nothing for a free offer.
    var priceAmount: Decimal { price?.amount ?? 0 }
    /// What the backend accepts for a length: within the range, on the slider's step.
    var hasValidLength: Bool {
        AppConfig.Coaches.offerMinutesRange.contains(minutes) && minutes.isMultiple(of: AppConfig.Coaches.offerMinutesStep)
    }

    /// Whether `other` is this offer with the same terms, its length and its price: what a request agreed to. The
    /// name is not part of it.
    func hasSameTerms(as other: CoachOffer) -> Bool {
        id == other.id && minutes == other.minutes && price == other.price
    }

    /// A lower-case UUID, the shape the backend expects of a client-chosen id.
    static func newID() -> String {
        UUID().uuidString.lowercased()
    }
}

/// A coach's reviews in numbers: how many, their mean and how many gave each number of stars.
nonisolated struct CoachRating: Hashable, Codable, Sendable {
    let count: Int
    /// The mean to one decimal, halves up; absent while nobody reviewed.
    let average: Double?
    /// `distribution[i]` counts the reviews with `i + 1` stars; five entries.
    let distribution: [Int]

    static let none = CoachRating(distribution: Array(repeating: 0, count: AppConfig.Coaches.starsRange.count))
    private static let tenths = 10

    init(count: Int, average: Double?, distribution: [Int]) {
        self.count = count
        self.average = average
        self.distribution = distribution
    }

    /// The aggregate of a distribution, by the backend's arithmetic.
    init(distribution: [Int]) {
        let total = distribution.reduce(0, +)
        let sum = distribution.enumerated().reduce(0) { $0 + ($1.offset + 1) * $1.element }
        // Half up in whole tenths, with integers, so 4.55 never lands on the wrong side of a binary fraction.
        let average = total >= 1 ? Double((sum * Self.tenths * 2 + total) / (total * 2)) / Double(Self.tenths) : nil
        self.init(count: total, average: average, distribution: distribution)
    }

    var hasReviews: Bool { count >= 1 }

    /// The rating with one more review of `stars`; stars outside the scale change nothing.
    func adding(stars: Int) -> CoachRating {
        guard distribution.indices.contains(stars - 1) else { return self }
        var next = distribution
        next[stars - 1] += 1
        return CoachRating(distribution: next)
    }

    /// The share of the reviews that gave `stars`, for the distribution bars; nothing while nobody reviewed.
    func share(of stars: Int) -> Double {
        guard hasReviews, distribution.indices.contains(stars - 1) else { return 0 }
        return Double(distribution[stars - 1]) / Double(count)
    }
}
