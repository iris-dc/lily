import Foundation
@testable import lily

extension CoachOffer {
    /// A sixty-minute lesson for €45 under a lower-case UUID, like a real offer's id.
    static func fixture(id: String = "0c0ac4e5-0000-4000-8000-000000000001",
                        name: String = "Private lesson",
                        minutes: Int = 60,
                        euros: Decimal? = 45,
                        packs: [OfferPack]? = nil) -> CoachOffer {
        CoachOffer(id: id,
                   name: name,
                   minutes: minutes,
                   price: euros.map { Price(amount: $0, currencyCode: "EUR") },
                   packs: packs)
    }
}

extension Coach {
    /// A listed tennis coach in Berlin with one offer and no reviews, every optional absent unless given; at the
    /// Tennis Club Tiergarten unless another venue, or none, is given.
    static func fixture(id: String = "coach-1",
                        displayName: String = "Marta Kowalska",
                        deleted: Bool? = nil,
                        headline: String = "Former WTA-ranked player, all levels",
                        types: [EventType] = [.tennis],
                        venueName: String? = "Tennis Club Tiergarten",
                        coordinate: Coordinate = AppConfig.Location.mockCenter,
                        timeZone: String = "Europe/Berlin",
                        offers: [CoachOffer] = [.fixture()],
                        rating: CoachRating = .none,
                        sessionCount: Int = 0,
                        listed: Bool = true,
                        availableDays: [Int]? = nil,
                        nextFreeAt: Date? = nil,
                        weeklyHours: [WeeklyHours]? = nil) -> Coach {
        Coach(id: id,
              displayName: displayName,
              deleted: deleted,
              headline: headline,
              about: "Sessions are built around one thing you want to fix.",
              types: types,
              venueName: venueName,
              coordinate: coordinate,
              timeZone: timeZone,
              offers: offers,
              rating: rating,
              sessionCount: sessionCount,
              listed: listed,
              availableDays: availableDays ?? weeklyHours?.availableDays ?? [],
              nextFreeAt: nextFreeAt,
              weeklyHours: weeklyHours,
              createdAt: Date(timeIntervalSince1970: 1_700_000_000))
    }
}

extension WeeklyHours {
    /// The same whole hours on each of `days`.
    static func fixture(days: [Int] = [1, 2, 3, 4, 5], from: Int = 17, to: Int = 21) -> WeeklyHours {
        WeeklyHours(days: days, from: ClockTime(hour: from), to: ClockTime(hour: to))
    }
}

extension HoursInterval {
    /// `"16:00"` to `"21:00"`, as the wire spells them.
    init(_ from: String, _ to: String) {
        self.init(from: ClockTime(wireText: from) ?? .midnight, to: ClockTime(wireText: to) ?? .midnight)
    }
}

extension Booking {
    /// A request waiting with the fixture coach, booked by the test user, starting at a fixed instant.
    static func fixture(id: String = "b00c1e00-0000-4000-8000-000000000001",
                        coach: Coach = .fixture(),
                        bookerId: String = TestFixtures.user.id,
                        bookerName: String = TestFixtures.displayName,
                        offer: CoachOffer? = nil,
                        startsAt: Date = Date(timeIntervalSince1970: 1_800_000_000),
                        note: String? = nil,
                        createdAt: Date = Date(timeIntervalSince1970: 1_799_000_000)) -> Booking {
        Booking(id: id,
                coach: coach,
                bookerId: bookerId,
                bookerName: bookerName,
                offer: offer ?? coach.offers[0],
                startsAt: startsAt,
                note: note,
                createdAt: createdAt)
    }

    /// The fixture as its booker reads it once it was approved and has ended: `canReview` set.
    static func reviewable(id: String = "b00c1e00-0000-4000-8000-000000000002", coach: Coach = .fixture()) -> Booking {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        return Booking.fixture(id: id, coach: coach, startsAt: start)
            .approving(at: start - .day)
            .read(by: .booker, now: start + 2 * .hour)
    }
}

extension CoachReview {
    static func fixture(id: String = "01J9REVIEW0000000000000001",
                        coachId: String = "coach-1",
                        authorId: String = "u-2",
                        authorName: String = "Piotr",
                        stars: Int = 5,
                        tags: [ReviewTag] = [.punctual],
                        text: String? = "Clear and patient.") -> CoachReview {
        CoachReview(id: id,
                    coachId: coachId,
                    authorId: authorId,
                    authorName: authorName,
                    stars: stars,
                    tags: tags,
                    text: text,
                    offerName: "Private lesson",
                    createdAt: Date(timeIntervalSince1970: 1_800_100_000))
    }
}

extension CoachDraft {
    /// A draft that passes validation: a tennis coach at the demo centre under the test caller's name, the spot
    /// set on the map and the venue named, with one offer and weekday evenings. Without a coordinate the draft
    /// has no spot at all.
    static func fixture(coordinate: Coordinate? = AppConfig.Location.mockCenter) -> CoachDraft {
        var draft = CoachDraft(timeZone: TimeZone(identifier: "Europe/Berlin") ?? .gmt)
        draft.displayName = TestFixtures.displayName
        draft.headline = "Club coach for adults"
        draft.about = "Beginners welcome."
        draft.types = [.tennis]
        draft.venueName = "Tennisplätze Monbijoupark"
        draft.area.pickSpot(coordinate)
        draft.offers = [.fixture(name: "Lesson", euros: 40)]
        draft.weeklyHours = [.fixture()]
        return draft
    }
}

extension BookingRequest {
    /// A request for the fixture offer (an hour for €45) unless another is given.
    static func fixture(coachID: String = "coach-1",
                        offer: CoachOffer = .fixture(),
                        startsAt: Date = Date(timeIntervalSince1970: 1_800_000_000),
                        note: String = "",
                        clientBookingId: String = "b00c1e00-0000-4000-8000-000000000001") -> BookingRequest {
        BookingRequest(coachID: coachID, offer: offer, startsAt: startsAt, note: note, clientBookingId: clientBookingId)
    }

    /// A request naming its offer by id alone, for a test that is not about the offer's terms: an hour, free.
    init(coachID: String,
         offerID: String,
         startsAt: Date,
         note: String = "",
         clientBookingId: String = CoachOffer.newID()) {
        self.init(coachID: coachID,
                  offer: CoachOffer(id: offerID, name: "Offer", minutes: 60),
                  startsAt: startsAt,
                  note: note,
                  clientBookingId: clientBookingId)
    }
}

/// Berlin and the instants the zone tests name by their local wall clock.
enum CoachTime {
    static let berlin = TimeZone(identifier: "Europe/Berlin")!
    static let newYork = TimeZone(identifier: "America/New_York")!
    static let kathmandu = TimeZone(identifier: "Asia/Kathmandu")!
    static let utc = TimeZone.gmt

    /// The instant a wall clock shows `yyyy-MM-dd HH:mm` in `zone`; a time the zone skips is a failure of the test.
    static func instant(_ day: String, _ time: String, in zone: TimeZone = berlin) -> Date {
        CalendarDay(wireText: day)!.instant(at: ClockTime(wireText: time)!, in: zone)!
    }

    /// The instant an ISO-8601 text names, as the wire would.
    static func utc(_ text: String) -> Date {
        APIJSONCoding.parseInstant(text)!
    }

    static func day(_ text: String) -> CalendarDay {
        CalendarDay(wireText: text)!
    }

    static func time(_ text: String) -> ClockTime {
        ClockTime(wireText: text)!
    }

    /// The time of day an instant shows on a wall clock in `zone`, as `HH:mm`.
    static func wallClock(_ instant: Date, in zone: TimeZone = berlin) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return ClockTime(instant, calendar: calendar).wireText
    }
}

/// Laurel's own JSON for the coaches wire shapes, copied from its strict-JSON suites (each sample names the
/// constant it is): a coach as it is listed and as its owner reads it, the slots, the schedule, a booking waiting
/// and one cancelled, the booker's list and the reviews.
extension ContractSamples {
    /// A listed coach as `GET /api/coaches` and `GET /api/coaches/{coachId}` answer one: no `weeklyHours`
    /// (`CoachControllerIt.COACH_JSON`).
    static let coach = #"""
    {"id":"sub-9","displayName":"Marta Kowalska","headline":"Former WTA-ranked player, all levels",\#
    "about":"One thing you want to fix per session.","types":["tennis"],"locationName":"Tennis Club Tiergarten",\#
    "latitude":52.5127,"longitude":13.337,"timeZone":"Europe/Berlin",\#
    "offers":[{"id":"0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d","name":"Private lesson","minutes":60,\#
    "price":{"amount":45,"currencyCode":"EUR"}},{"id":"1b2c3d4e-5f6a-4b7c-9d8e-0f1a2b3c4d5e","name":"Trial","minutes":45}],\#
    "rating":{"count":38,"average":4.9,"distribution":[0,0,0,3,35]},"sessionCount":214,"listed":true,\#
    "availableDays":[1,2,4,6],"nextFreeAt":"2026-12-08T15:00:00Z","createdAt":"2026-11-01T09:00:00Z"}
    """#
    /// A new coach who paused: an empty `about`, no `average`, no `nextFreeAt` (`CoachControllerIt.NEW_COACH_JSON`).
    static let newPausedCoach = #"""
    {"id":"sub-8","displayName":"Daniel Okafor","headline":"Shooting and footwork","about":"",\#
    "types":["basketball","fitness"],"locationName":"Mauerpark Courts","latitude":52.5437,"longitude":13.4027,\#
    "timeZone":"Europe/Berlin","offers":[{"id":"1b2c3d4e-5f6a-4b7c-9d8e-0f1a2b3c4d5e","name":"Trial","minutes":45}],\#
    "rating":{"count":0,"distribution":[0,0,0,0,0]},"sessionCount":0,"listed":false,"availableDays":[6,7],\#
    "createdAt":"2026-12-01T09:00:00Z"}
    """#
    /// The caller's own coach as `GET` and `PUT /api/me/coach` answer it: with `weeklyHours`
    /// (`MyCoachControllerIt.MINE_JSON`).
    static let ownCoach = #"""
    {"id":"sub-1","displayName":"Marta Kowalska","headline":"Former WTA-ranked player, all levels",\#
    "about":"One thing you want to fix per session.","types":["tennis"],"locationName":"Tennis Club Tiergarten",\#
    "latitude":52.5127,"longitude":13.337,"timeZone":"Europe/Berlin",\#
    "offers":[{"id":"0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d","name":"Private lesson","minutes":60,\#
    "price":{"amount":45,"currencyCode":"EUR"}},{"id":"1b2c3d4e-5f6a-4b7c-9d8e-0f1a2b3c4d5e","name":"Trial","minutes":45}],\#
    "rating":{"count":38,"average":4.9,"distribution":[0,0,0,3,35]},"sessionCount":214,"listed":true,\#
    "availableDays":[1,2,4,6],"nextFreeAt":"2026-12-08T15:00:00Z",\#
    "weeklyHours":[{"days":[1,2,4],"from":"16:00","to":"21:00"},{"days":[6],"from":"09:00","to":"14:00"}],\#
    "createdAt":"2026-11-01T09:00:00Z"}
    """#
    /// `GET /api/coaches`: both coaches in one page without a cursor (`CoachControllerIt`).
    static let coachList = #"{"items":[\#(coach),\#(newPausedCoach)]}"#
    /// `GET /api/coaches/{coachId}/slots`: a held start and a free one (`CoachControllerIt.SLOTS_JSON`).
    static let coachSlots = #"""
    {"timeZone":"Europe/Berlin","stepMinutes":30,"from":"2026-12-07","days":2,\#
    "slots":[{"startsAt":"2026-12-07T15:00:00Z","free":false},{"startsAt":"2026-12-07T15:30:00Z","free":true}]}
    """#
    /// A request waiting, as its booker reads it: no `cancelledBy`, `answeredAt` or `sessionsTogether`
    /// (`BookingControllerIt.PENDING_JSON`).
    static let booking = #"""
    {"id":"b00c1e00-0000-4000-8000-000000000001","coachId":"sub-9","coachName":"Marta Kowalska","bookerId":"sub-1",\#
    "bookerName":"Piotr","offer":{"id":"0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d","name":"Private lesson","minutes":60,\#
    "price":{"amount":45,"currencyCode":"EUR"}},"startsAt":"2026-12-08T17:00:00Z","endsAt":"2026-12-08T18:00:00Z",\#
    "status":"pending","note":"First session. I would like to work on my backhand.","types":["tennis"],\#
    "locationName":"Tennis Club Tiergarten","latitude":52.5127,"longitude":13.337,"timeZone":"Europe/Berlin",\#
    "createdAt":"2026-12-06T12:00:00Z","reviewed":false,"canReview":false}
    """#
    /// A free session its booker cancelled, as the coach reads it: both accounts deleted, every optional but `note`
    /// (`BookingControllerIt.CANCELLED_JSON`).
    static let cancelledBooking = #"""
    {"id":"b2","coachId":"sub-1","coachName":"Player","coachDeleted":true,"bookerId":"sub-7","bookerName":"Player",\#
    "bookerDeleted":true,"offer":{"id":"1b2c3d4e-5f6a-4b7c-9d8e-0f1a2b3c4d5e","name":"Trial","minutes":45},\#
    "startsAt":"2026-12-08T17:00:00Z","endsAt":"2026-12-08T17:45:00Z","status":"cancelled","cancelledBy":"booker",\#
    "types":["yoga","running"],"locationName":"Volkspark Friedrichshain","latitude":52.5286,"longitude":13.4336,\#
    "timeZone":"Europe/Berlin","createdAt":"2026-12-01T09:00:00Z","answeredAt":"2026-12-02T10:00:00Z","reviewed":true,\#
    "canReview":false,"sessionsTogether":2}
    """#
    /// `GET /api/me/bookings?role=booker` as `BookingController` served it: one booking of Laurel's tests in two
    /// states, reviewed and waiting, so both items carry its id.
    static let bookingList = #"""
    {"items":[{"id":"b00c1e00-0000-4000-8000-000000000001","coachId":"c1","coachName":"Marta","bookerId":"u1",\#
    "bookerName":"Piotr","offer":{"id":"0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d","name":"Private lesson","minutes":60,\#
    "price":{"amount":45,"currencyCode":"EUR"}},"startsAt":"2026-12-07T16:00:00Z","endsAt":"2026-12-07T17:00:00Z",\#
    "status":"approved","note":"First session","types":["tennis"],"locationName":"Tennis Club Tiergarten",\#
    "latitude":52.5127,"longitude":13.337,"timeZone":"Europe/Berlin","createdAt":"2026-12-06T12:00:00Z",\#
    "answeredAt":"2026-12-06T13:00:00Z","reviewed":true,"canReview":false},\#
    {"id":"b00c1e00-0000-4000-8000-000000000001","coachId":"c1","coachName":"Marta","bookerId":"u1",\#
    "bookerName":"Piotr","offer":{"id":"0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d","name":"Private lesson","minutes":60,\#
    "price":{"amount":45,"currencyCode":"EUR"}},"startsAt":"2026-12-07T16:00:00Z","endsAt":"2026-12-07T17:00:00Z",\#
    "status":"pending","note":"First session","types":["tennis"],"locationName":"Tennis Club Tiergarten",\#
    "latitude":52.5127,"longitude":13.337,"timeZone":"Europe/Berlin","createdAt":"2026-12-06T12:00:00Z",\#
    "reviewed":false,"canReview":false}]}
    """#
    /// `GET /api/me/coach/schedule`: a date with hours of its own, one without any, no booking in the range
    /// (`MyCoachControllerIt.SCHEDULE_JSON`).
    static let coachSchedule = #"""
    {"timeZone":"Europe/Berlin","stepMinutes":30,\#
    "days":[{"date":"2026-12-07","hours":[{"from":"08:00","to":"09:30"}],"overridden":true},\#
    {"date":"2026-12-08","hours":[],"overridden":false}],"bookings":[]}
    """#
    /// A review with tags and a text (`ReviewControllerIt.REVIEW_JSON`).
    static let coachReview = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FAV","coachId":"sub-9","authorId":"sub-1","authorName":"Piotr","stars":5,\#
    "tags":["clear_explanations","punctual"],"text":"Fixed my serve toss in one session. Clear and patient.",\#
    "offerName":"Private lesson","createdAt":"2026-12-02T18:30:00Z"}
    """#
    /// A review of stars alone by a deleted author (`ReviewControllerIt.BARE_REVIEW_JSON`).
    static let bareCoachReview = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FAT","coachId":"sub-9","authorId":"sub-7","authorName":"Player",\#
    "authorDeleted":true,"stars":3,"tags":[],"offerName":"Trial","createdAt":"2026-11-20T09:00:00Z"}
    """#
    /// `GET /api/coaches/{coachId}/reviews` with more to come: the cursor is opaque (`ReviewControllerIt.PAGE_JSON`).
    static let coachReviewPage = #"""
    {"items":[\#(coachReview),\#(bareCoachReview)],"nextCursor":"eyJjb2FjaElkIjp7IlMiOiJzdWItOSJ9fQ"}
    """#
    /// The last page of the same: no `nextCursor` (`ReviewControllerIt.LAST_PAGE_JSON`).
    static let lastCoachReviewPage = #"{"items":[\#(bareCoachReview)]}"#
}
