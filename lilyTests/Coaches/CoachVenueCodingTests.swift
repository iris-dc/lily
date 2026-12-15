import Foundation
import Testing
@testable import lily

/// A coach without a venue on the wire: the venue's name is absent, never `null` or empty, on the way in and on
/// the way out, on the coach, on a booking's snapshot, on a notice and on a conversation's row; the spot is
/// always there.
@MainActor
struct CoachVenueCodingTests {
    private static let spot = Coordinate(latitude: 52.5127, longitude: 13.337)

    @Test func theSamplesReallyLeaveTheVenueOut() {
        let samples = [ContractSamples.coachWithoutVenue, ContractSamples.ownCoachWithoutVenue,
                       ContractSamples.bookingWithoutVenue, ContractSamples.inboxBookingApprovedWithoutVenue,
                       ContractSamples.bookingApprovedRowWithoutVenue]
        #expect(samples.allSatisfy { !$0.contains("locationName") && !$0.contains("meetingPoint") })
        let row = ContractSamples.bookingApprovedRowWithoutVenue
        #expect(!row.contains("latitude") && !row.contains("longitude"), "a row's position comes only with a venue")
        #expect(row.hasSuffix(#""event":"approved"}}"#), "and what is left is still the row")
    }

    @Test func aCoachWithoutAVenueDecodesWithItsSpotAlone() throws {
        let coach = try ContractSamples.decode(Coach.self, from: ContractSamples.coachWithoutVenue)
        #expect(coach.locationName == nil && coach.venueName == nil && coach.venue == nil)
        #expect(coach.coordinate == Self.spot && coach.meetingPoint == nil && coach.displayName == "Marta Kowalska")
        #expect(coach.distance(from: Self.spot)?.value == 0 && coach.distance(from: nil) == nil, "found by the spot")

        let own = try ContractSamples.decode(Coach.self, from: ContractSamples.ownCoachWithoutVenue)
        #expect(own.venue == nil && own.weeklyHours?.count == 2)
        let named = try ContractSamples.decode(Coach.self, from: ContractSamples.coach)
        #expect(named.venue == EventLocation(name: "Tennis Club Tiergarten", coordinate: Self.spot))
    }

    /// One coach without a venue must not fail the page it is listed on.
    @Test func aListHoldsCoachesWithAndWithoutAVenue() throws {
        let page = try ContractSamples.decode(Page<Coach>.self, from: ContractSamples.coachListWithoutVenue)
        #expect(page.items.map { $0.venueName } == ["Tennis Club Tiergarten", nil])
    }

    /// The contract never sends a blank name; one that came all the same is no venue.
    @Test func aBlankVenueNameReadsAsNone() throws {
        let blank = ContractSamples.coach.replacingOccurrences(of: "Tennis Club Tiergarten", with: "  ")
        let coach = try ContractSamples.decode(Coach.self, from: blank)
        #expect(coach.locationName == "  " && coach.venueName == nil && coach.venue == nil)
    }

    @Test func aBookingWithoutAVenueDecodesWithItsSpotAlone() throws {
        let booking = try ContractSamples.decode(Booking.self, from: ContractSamples.bookingWithoutVenue)
        #expect(booking.locationName == nil && booking.venue == nil && booking.coordinate == Self.spot)
        #expect(booking.meetingPoint == nil && booking.status == .pending && booking.zone == CoachTime.berlin)
    }

    /// What is absent is left out on the way back, never written as `null` or empty, so a snapshot reads as the
    /// answer did.
    @Test func aCoachAndABookingWithoutAVenueGoBackOutWithoutTheKey() throws {
        let coach = try ContractSamples.decode(Coach.self, from: ContractSamples.coachWithoutVenue)
        let booking = try ContractSamples.decode(Booking.self, from: ContractSamples.bookingWithoutVenue)

        let coachOut = try ContractSamples.jsonObject(of: coach)
        let bookingOut = try ContractSamples.jsonObject(of: booking)
        #expect(coachOut["locationName"] == nil && coachOut["latitude"] as? Double == 52.5127)
        #expect(bookingOut["locationName"] == nil && bookingOut["longitude"] as? Double == 13.337)

        let (encoder, decoder) = (APIJSONCoding.makeEncoder(), APIJSONCoding.makeDecoder())
        let coachAgain = try decoder.decode(Coach.self, from: try encoder.encode(coach))
        let bookingAgain = try decoder.decode(Booking.self, from: try encoder.encode(booking))
        #expect(coachAgain == coach && bookingAgain == booking)
    }

    /// A request takes its coach's place as it stands: the spot, and the venue only where there is one.
    @Test func aRequestTakesTheSpotAndNoVenueFromACoachWithoutOne() {
        let free = Booking.fixture(coach: .fixture(venueName: nil))
        #expect(free.locationName == nil && free.venue == nil && free.coordinate == AppConfig.Location.mockCenter)
        let club = EventLocation(name: "Tennis Club Tiergarten", coordinate: AppConfig.Location.mockCenter)
        #expect(Booking.fixture().venue == club)
    }

    /// The inbox's notice and the conversation's row of such a session carry no venue either.
    @Test func aNoticeAndARowWithoutAVenueDecodeAndSayNoPlace() throws {
        let item = try ContractSamples.decode(InboxItem.self, from: ContractSamples.inboxBookingApprovedWithoutVenue)
        let notice = try #require(item.booking)
        #expect(item.kind == .bookingApproved && notice.locationName == nil && notice.venueName == nil)
        let noticeOut = try ContractSamples.jsonObject(of: item)
        #expect((noticeOut["booking"] as? [String: Any])?["locationName"] == nil)

        let row = try ContractSamples.decode(ChatMessage.self, from: ContractSamples.bookingApprovedRowWithoutVenue)
        let card = try #require(row.booking)
        #expect(card.event == .approved && card.place == nil && card.placeLine == nil)
        #expect(card.latitude == nil && card.longitude == nil && card.meetingPoint == nil)
        #expect(card.wayThere(at: card.startsAt - .day) == nil && card.calendarDraft(with: "Marta") == nil)
    }
}
