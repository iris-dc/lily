import Foundation
import Testing
@testable import lily

/// The coaches wire shapes as Laurel answers them, decoded and encoded with the app's conventions.
struct CoachCodingTests {
    @Test func aCoachDecodesEveryContractField() throws {
        let coach = try ContractSamples.decode(Coach.self, from: ContractSamples.coach)

        #expect(coach.id == "sub-9" && coach.displayName == "Marta Kowalska" && !coach.isDeleted)
        #expect(coach.headline == "Former WTA-ranked player, all levels" && coach.about.hasPrefix("One thing"))
        #expect(coach.types == [.tennis] && coach.locationName == "Tennis Club Tiergarten")
        #expect(coach.coordinate == Coordinate(latitude: 52.5127, longitude: 13.337) && coach.venue?.name == coach.locationName)
        #expect(coach.timeZone == "Europe/Berlin" && coach.zone == CoachTime.berlin)
        #expect(coach.offers.map(\.name) == ["Private lesson", "Trial"] && coach.offers.map(\.minutes) == [60, 45])
        #expect(coach.offers[0].price == Price(amount: 45, currencyCode: "EUR") && coach.offers[1].price == nil)
        #expect(coach.rating == CoachRating(count: 38, average: 4.9, distribution: [0, 0, 0, 3, 35]) && !coach.isNew)
        #expect(coach.sessionCount == 214 && coach.listed && coach.availableDays == [1, 2, 4, 6])
        #expect(coach.nextFreeAt == APIJSONCoding.parseInstant("2026-12-08T15:00:00Z") && coach.weeklyHours == nil)
        #expect(coach.createdAt == APIJSONCoding.parseInstant("2026-11-01T09:00:00Z"))
        #expect(coach.cheapestOffer?.name == "Trial" && coach.shortestOffer?.name == "Trial", "a free offer is the cheapest")
        #expect(coach.offer(id: "0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d")?.name == "Private lesson" && coach.offer(id: "x") == nil)
        #expect(coach.isCoached(by: "sub-9") && !coach.isCoached(by: nil))
    }

    /// The caller's own coach carries the general hours, and they name the days it is available on.
    @Test func theCallersOwnCoachDecodesItsHours() throws {
        let coach = try ContractSamples.decode(Coach.self, from: ContractSamples.ownCoach)

        #expect(coach.id == "sub-1" && coach.listed && coach.rating.average == 4.9 && coach.nextFreeAt != nil)
        #expect(coach.weeklyHours == [.fixture(days: [1, 2, 4], from: 16, to: 21), .fixture(days: [6], from: 9, to: 14)])
        #expect(coach.weeklyHours?.availableDays == coach.availableDays)
    }

    /// A new coach who paused has no average and no next free start, and wrote nothing about themselves.
    @Test func aNewPausedCoachDecodesItsAbsentOptionals() throws {
        let coach = try ContractSamples.decode(Coach.self, from: ContractSamples.newPausedCoach)

        #expect(coach.id == "sub-8" && coach.about.isEmpty && coach.types == [.basketball, .fitness] && !coach.listed)
        #expect(coach.rating == .none && coach.rating.average == nil && coach.isNew && coach.nextFreeAt == nil)
        #expect(coach.weeklyHours == nil && coach.availableDays == [6, 7] && coach.sessionCount == 0)
    }

    @Test func theListIsAPageWithoutACursor() throws {
        let page = try ContractSamples.decode(Page<Coach>.self, from: ContractSamples.coachList)
        #expect(page.items.map(\.displayName) == ["Marta Kowalska", "Daniel Okafor"] && page.nextCursor == nil)
    }

    /// A sport, a zone and keys a newer backend adds never fail the page.
    @Test func aCoachOfAnUnseenSportOrZoneStillDecodes() throws {
        let json = ContractSamples.coach
            .replacingOccurrences(of: #""types":["tennis"]"#, with: #""types":["quidditch"],"verified":true"#)
            .replacingOccurrences(of: "Europe/Berlin", with: "Mars/Olympus")
        let coach = try ContractSamples.decode(Coach.self, from: json)
        #expect(coach.types == [.unknown("quidditch")] && coach.zone == .gmt)
    }

    /// The two keys whose request counterparts are optional default when missing; anything else missing fails.
    @Test func aMissingAboutOrTagsReadAsEmpty() throws {
        let bare = ContractSamples.newPausedCoach.replacingOccurrences(of: #""about":"","#, with: "")
        #expect(try ContractSamples.decode(Coach.self, from: bare).about.isEmpty)
        let untagged = ContractSamples.bareCoachReview.replacingOccurrences(of: #""tags":[],"#, with: "")
        #expect(try ContractSamples.decode(CoachReview.self, from: untagged).tags.isEmpty)

        let headline = #""headline":"Former WTA-ranked player, all levels","#
        let headless = ContractSamples.coach.replacingOccurrences(of: headline, with: "")
        #expect(throws: DecodingError.self) { try ContractSamples.decode(Coach.self, from: headless) }
        let starless = ContractSamples.coachReview.replacingOccurrences(of: #""stars":5,"#, with: "")
        #expect(throws: DecodingError.self) { try ContractSamples.decode(CoachReview.self, from: starless) }
    }

    @Test func slotsDecodeTheirRangeAndStarts() throws {
        let slots = try ContractSamples.decode(CoachSlots.self, from: ContractSamples.coachSlots)
        #expect(slots.timeZone == "Europe/Berlin" && slots.stepMinutes == 30 && slots.days == 2)
        #expect(slots.from == CoachTime.day("2026-12-07") && slots.slots.map(\.free) == [false, true])
        #expect(slots.slots[0].startsAt == CoachTime.instant("2026-12-07", "16:00") && slots.firstFree == slots.slots[1])
    }

    @Test func aBookingDecodesWithAbsentOptionals() throws {
        let booking = try ContractSamples.decode(Booking.self, from: ContractSamples.booking)

        #expect(booking.id == "b00c1e00-0000-4000-8000-000000000001" && booking.coachId == "sub-9" && booking.bookerId == "sub-1")
        #expect(booking.coachName == "Marta Kowalska" && booking.bookerName == "Piotr")
        #expect(!booking.isCoachDeleted && !booking.isBookerDeleted && booking.offer.name == "Private lesson")
        #expect(booking.startsAt == APIJSONCoding.parseInstant("2026-12-08T17:00:00Z"))
        #expect(booking.endsAt == APIJSONCoding.parseInstant("2026-12-08T18:00:00Z"))
        #expect(booking.status == .pending && booking.cancelledBy == nil && booking.answeredAt == nil)
        #expect(booking.note == "First session. I would like to work on my backhand." && booking.types == [.tennis])
        #expect(booking.venue?.name == "Tennis Club Tiergarten" && booking.zone == CoachTime.berlin)
        #expect(!booking.reviewed && !booking.canReview && booking.sessionsTogether == nil && booking.isNewClient)
        #expect(booking.role(of: "sub-1") == .booker && booking.role(of: "sub-9") == .coach && booking.role(of: "sub-2") == nil)
    }

    @Test func aBookingDecodesEveryOptional() throws {
        let booking = try ContractSamples.decode(Booking.self, from: ContractSamples.cancelledBooking)

        #expect(booking.id == "b2" && booking.status == .cancelled && booking.cancelledBy == .booker)
        #expect(booking.answeredAt == APIJSONCoding.parseInstant("2026-12-02T10:00:00Z"))
        #expect(booking.endsAt == APIJSONCoding.parseInstant("2026-12-08T17:45:00Z") && booking.types == [.yoga, .running])
        #expect(booking.isBookerDeleted && booking.isCoachDeleted && booking.offer.price == nil && booking.offer.isFree)
        #expect(booking.note == nil && booking.sessionsTogether == 2 && !booking.isNewClient)
        #expect(booking.reviewed && !booking.canReview)
    }

    /// The booker's list is a page without a cursor; the sessions together are on the coach's reads alone.
    @Test func theBookersListIsAPageWithoutACursor() throws {
        let page = try ContractSamples.decode(Page<Booking>.self, from: ContractSamples.bookingList)
        try #require(page.items.count == 2 && page.nextCursor == nil)
        let (session, request) = (page.items[0], page.items[1])

        #expect(session.status == .approved && session.reviewed && !session.canReview)
        #expect(session.answeredAt == APIJSONCoding.parseInstant("2026-12-06T13:00:00Z"))
        #expect(request.status == .pending && !request.reviewed && request.answeredAt == nil)
        #expect(page.items.allSatisfy { $0.role(of: "u1") == .booker && $0.coachId == "c1" && $0.sessionsTogether == nil })
    }

    /// A status and a side this build does not know are kept by name, so the list still decodes.
    @Test func aBookingOfAnUnseenStatusOrSideStillDecodes() throws {
        let json = ContractSamples.cancelledBooking
            .replacingOccurrences(of: #""status":"cancelled""#, with: #""status":"no_show""#)
            .replacingOccurrences(of: #""cancelledBy":"booker""#, with: #""cancelledBy":"operator""#)
        let booking = try ContractSamples.decode(Booking.self, from: json)
        #expect(booking.status == .unknown("no_show") && booking.status.isUnknown && booking.status.displayName == "no_show")
        #expect(booking.cancelledBy == .unknown("operator"))
        #expect(!booking.canCancel(now: .distantPast) && !booking.canAnswer(now: .distantPast), "nothing is offered for it")
    }

    @Test func theScheduleDecodesItsDaysAndBookings() throws {
        let schedule = try ContractSamples.decode(CoachSchedule.self, from: ContractSamples.coachSchedule)
        #expect(schedule.zone == CoachTime.berlin && schedule.stepMinutes == 30 && schedule.bookings.isEmpty)
        #expect(schedule.days.map(\.date) == [CoachTime.day("2026-12-07"), CoachTime.day("2026-12-08")])
        #expect(schedule.days[0].hours == [HoursInterval("08:00", "09:30")] && schedule.days[0].overridden)
        #expect(schedule.days[1].hours.isEmpty && !schedule.days[1].overridden)
        #expect(schedule.day(CoachTime.day("2026-12-08")) == schedule.days[1] && schedule.day(CoachTime.day("2026-12-09")) == nil)

        // The backend's sample has no booking in its range; one of its own bookings stands in to read the list.
        let json = ContractSamples.coachSchedule
            .replacingOccurrences(of: #""bookings":[]"#, with: #""bookings":[\#(ContractSamples.cancelledBooking)]"#)
        let booked = try ContractSamples.decode(CoachSchedule.self, from: json)
        #expect(booked.bookings.map(\.id) == ["b2"] && booked.days == schedule.days)
    }

    @Test func reviewsDecodeWithTagsAndWithoutText() throws {
        let page = try ContractSamples.decode(Page<CoachReview>.self, from: ContractSamples.coachReviewPage)
        let (full, bare) = (page.items[0], page.items[1])

        #expect(page.nextCursor == "eyJjb2FjaElkIjp7IlMiOiJzdWItOSJ9fQ")
        #expect(full.coachId == "sub-9" && full.authorId == "sub-1" && full.authorName == "Piotr" && !full.isAuthorDeleted)
        #expect(full.stars == 5 && full.tags == [.clearExplanations, .punctual] && full.text?.hasPrefix("Fixed my serve") == true)
        #expect(full.offerName == "Private lesson" && full.createdAt == APIJSONCoding.parseInstant("2026-12-02T18:30:00Z"))
        #expect(bare.isAuthorDeleted && bare.stars == 3 && bare.tags.isEmpty && bare.text == nil)
    }

    @Test func theLastPageOfReviewsHasNoCursor() throws {
        let page = try ContractSamples.decode(Page<CoachReview>.self, from: ContractSamples.lastCoachReviewPage)
        #expect(page.items.map(\.id) == ["01ARYZ6S41TSV4RRFFQ69G5FAT"] && page.nextCursor == nil)
    }

    /// A tag a newer backend adds decodes, goes back out as it came and is left out of what the card shows.
    @Test func anUnseenReviewTagIsKeptAndNotShown() throws {
        let json = ContractSamples.coachReview.replacingOccurrences(of: #""punctual""#, with: #""great_with_kids""#)
        let review = try ContractSamples.decode(CoachReview.self, from: json)
        #expect(review.tags == [.clearExplanations, .unknown("great_with_kids")] && review.shownTags == [.clearExplanations])
        #expect(ReviewTag.known.map(\.wireName) == ["clear_explanations", "punctual", "great_drills", "good_value", "friendly",
                                                    "motivating"])
        #expect(BookingStatus.known.map(\.wireName) == ["pending", "approved", "declined", "cancelled", "expired"])
        #expect(BookingRole.known.map(\.wireName) == ["booker", "coach"])
    }

    /// `PUT /api/me/coach`: the contract's ten keys for a coach at a venue, the place flat, the hours as `HH:mm`,
    /// a blank about omitted (a coach without a venue: `CoachMeetingPointTests`, `RemoteCoachVenueTests`).
    @Test func theSavePayloadCarriesTheContractsKeys() throws {
        var draft = CoachDraft.fixture()
        draft.headline = "  Club coach for adults  "
        draft.offers = [.fixture(name: " Lesson ", euros: 40), .fixture(id: "0c0ac4e5-0000-4000-8000-000000000002", euros: nil)]
        let json = try ContractSamples.jsonObject(of: try #require(SaveCoachPayload(draft: draft)))

        #expect(Set(json.keys) == ["headline", "about", "types", "locationName", "latitude", "longitude", "timeZone", "offers",
                                   "weeklyHours", "listed"])
        #expect(json["headline"] as? String == "Club coach for adults" && json["types"] as? [String] == ["tennis"])
        #expect(json["latitude"] as? Double == 52.52 && json["timeZone"] as? String == "Europe/Berlin")
        #expect(json["listed"] as? Bool == true)
        let offers = try #require(json["offers"] as? [[String: Any]])
        #expect(offers[0]["name"] as? String == "Lesson" && offers[0]["minutes"] as? Int == 60 && offers[1]["price"] == nil)
        #expect((offers[0]["price"] as? [String: Any])?["currencyCode"] as? String == "EUR")
        let hours = try #require(json["weeklyHours"] as? [[String: Any]])
        #expect(hours[0]["from"] as? String == "17:00" && hours[0]["to"] as? String == "21:00")
        #expect(hours[0]["days"] as? [Int] == [1, 2, 3, 4, 5])

        draft.about = "   "
        let blank = try ContractSamples.jsonObject(of: try #require(SaveCoachPayload(draft: draft)))
        #expect(blank["about"] == nil)
        #expect(SaveCoachPayload(draft: .fixture(coordinate: nil)) == nil, "a draft without a spot never reaches the wire")
    }

    /// The request, the review and the override bodies: optionals omitted, never `null`.
    @Test func theBookingReviewAndOverridePayloadsOmitWhatIsNotSet() throws {
        let request = BookingRequestPayload(request: .fixture(startsAt: CoachTime.instant("2026-12-08", "18:00"), note: "  "))
        let body = try ContractSamples.jsonObject(of: request)
        #expect(Set(body.keys) == ["clientBookingId", "offerId", "startsAt", "minutes", "price"])
        #expect(body["startsAt"] as? String == "2026-12-08T17:00:00Z" && body["minutes"] as? Int == 60)
        #expect(body["price"] as? [String: AnyHashable] == ["amount": 45, "currencyCode": "EUR"])
        let free = BookingRequestPayload(request: .fixture(offer: .fixture(minutes: 45, euros: nil)))
        #expect(Set(try ContractSamples.jsonObject(of: free).keys) == ["clientBookingId", "offerId", "startsAt", "minutes"])
        let noted = try ContractSamples.jsonObject(of: BookingRequestPayload(request: .fixture(note: " Backhand, please ")))
        #expect(noted["note"] as? String == "Backhand, please")

        let stars = try ContractSamples.jsonObject(of: ReviewPayload(draft: ReviewDraft(stars: 4)))
        #expect(Set(stars.keys) == ["stars"] && stars["stars"] as? Int == 4)
        let review = ReviewDraft(stars: 5, tags: [.greatDrills], text: " Gold ")
        let full = try ContractSamples.jsonObject(of: ReviewPayload(draft: review))
        #expect(full["tags"] as? [String] == ["great_drills"] && full["text"] as? String == "Gold")

        let closed = try APIJSONCoding.makeEncoder().encode(HoursOverridePayload(hours: []))
        #expect(String(bytes: closed, encoding: .utf8) == #"{"hours":[]}"#)
        let open = try ContractSamples.jsonObject(of: HoursOverridePayload(hours: [HoursInterval("09:00", "12:30")]))
        #expect((open["hours"] as? [[String: String]]) == [["from": "09:00", "to": "12:30"]])
    }

    /// A type that decodes what it encodes keeps the caller's coach and the bookings intact in a snapshot.
    @Test func theWireTypesRoundTrip() throws {
        let coach = try ContractSamples.decode(Coach.self, from: ContractSamples.ownCoach)
        let booking = try ContractSamples.decode(Booking.self, from: ContractSamples.cancelledBooking)
        let encoder = APIJSONCoding.makeEncoder()
        let decoder = APIJSONCoding.makeDecoder()
        let coachAgain = try decoder.decode(Coach.self, from: try encoder.encode(coach))
        let bookingAgain = try decoder.decode(Booking.self, from: try encoder.encode(booking))
        #expect(coachAgain == coach && bookingAgain == booking)
    }

    /// A price with cents goes from the coach's offer into the request's body digit for digit: the backend compares
    /// it with the offer's, and a binary fraction on the way would read as an offer changed.
    @Test func aFractionalPriceReachesTheRequestBodyExactly() throws {
        let json = ContractSamples.coach.replacingOccurrences(of: #""amount":45,"#, with: #""amount":19.99,"#)
        let coach = try ContractSamples.decode(Coach.self, from: json)
        let offer = try #require(coach.offers.first)
        let amount = try #require(Decimal(string: "19.99"))
        #expect(offer.price?.amount == amount)

        let request = BookingRequest(coachID: coach.id, offer: offer, startsAt: CoachTime.utc("2026-12-08T17:00:00Z"))
        let body = try APIJSONCoding.makeEncoder().encode(BookingRequestPayload(request: request))
        let text = try #require(String(bytes: body, encoding: .utf8))
        let isExact = text.contains(#""amount":19.99,"#) || text.contains(#""amount":19.99}"#)
        #expect(isExact, "the body is \(text)")
        let sent = try APIJSONCoding.makeDecoder().decode(SentPrice.self, from: body)
        #expect(sent.price == Price(amount: amount, currencyCode: "EUR"))
    }
}

/// The price of a booking request's body, read back as the backend reads it.
private struct SentPrice: Decodable {
    let price: Price
}
