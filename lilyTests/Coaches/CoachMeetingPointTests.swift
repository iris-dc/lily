import Foundation
import Testing
@testable import lily

/// The meeting point and the usual invitation on the wire and in the draft: both optional, read when they are
/// there and left out when they are not, the meeting point a coach's own to set and held to its limit.
@MainActor
struct CoachMeetingPointTests {
    private static let point = "Clubhouse door, court 3"
    private static let zone = #""timeZone":"Europe/Berlin","#
    private static let withPoint = #""meetingPoint":"Clubhouse door, court 3","timeZone":"Europe/Berlin","#
    private static let created = #""createdAt":"2026-11-01T09:00:00Z""#

    /// An answer of a backend that knows no meeting point decodes with none; one that has it carries it.
    @Test func aCoachAndABookingDecodeWithAndWithoutAMeetingPoint() throws {
        let plain = try ContractSamples.decode(Coach.self, from: ContractSamples.coach)
        let coach = try ContractSamples.decode(Coach.self, from: Self.withMeetingPoint(ContractSamples.coach))
        #expect(plain.meetingPoint == nil && plain.invitationText == nil)
        #expect(coach.meetingPoint == Self.point && coach.invitationText == nil && coach.timeZone == plain.timeZone)

        let request = try ContractSamples.decode(Booking.self, from: ContractSamples.booking)
        let held = try ContractSamples.decode(Booking.self, from: Self.withMeetingPoint(ContractSamples.booking))
        #expect(request.meetingPoint == nil && held.meetingPoint == Self.point && held.locationName == request.locationName)
    }

    /// A sample as a backend that knows the meeting point answers it: the key beside the zone's.
    private static func withMeetingPoint(_ json: String) -> String {
        json.replacingOccurrences(of: zone, with: withPoint)
    }

    /// The usual invitation comes with the caller's own coach alone.
    @Test func theCallersOwnCoachDecodesItsUsualInvitation() throws {
        let invitation = #""invitationText":"Bring water and flat shoes.","createdAt":"2026-11-01T09:00:00Z""#
        let json = ContractSamples.ownCoach.replacingOccurrences(of: Self.created, with: invitation)
        let own = try ContractSamples.decode(Coach.self, from: json)
        let without = try ContractSamples.decode(Coach.self, from: ContractSamples.ownCoach)

        #expect(own.invitationText == "Bring water and flat shoes." && own.weeklyHours?.count == 2)
        #expect(without.invitationText == nil && without.weeklyHours == own.weeklyHours)
    }

    /// What is absent is left out on the way back, never written as `null`, so a snapshot reads as the answer did.
    @Test func theNewFieldsRoundTripAndAreOmittedWhenAbsent() throws {
        let coach = Coach.fixture(weeklyHours: [.fixture()])
        let full = Coach(id: coach.id,
                         displayName: coach.displayName,
                         headline: coach.headline,
                         types: coach.types,
                         venueName: coach.venueName,
                         coordinate: coach.coordinate,
                         meetingPoint: Self.point,
                         timeZone: coach.timeZone,
                         offers: coach.offers,
                         invitationText: "Bring water.",
                         createdAt: coach.createdAt)
        let booking = Booking.fixture(coach: full)
        let (encoder, decoder) = (APIJSONCoding.makeEncoder(), APIJSONCoding.makeDecoder())

        let coachAgain = try decoder.decode(Coach.self, from: try encoder.encode(full))
        let bookingAgain = try decoder.decode(Booking.self, from: try encoder.encode(booking))
        #expect(coachAgain == full && bookingAgain == booking && booking.meetingPoint == Self.point)

        let bare = try ContractSamples.jsonObject(of: coach)
        let bareBooking = try ContractSamples.jsonObject(of: Booking.fixture(coach: coach))
        let sent = try ContractSamples.jsonObject(of: full)
        #expect(bare["meetingPoint"] == nil && bare["invitationText"] == nil && bareBooking["meetingPoint"] == nil)
        #expect(sent["meetingPoint"] as? String == Self.point && sent["invitationText"] as? String == "Bring water.")
    }

    /// A request takes the meeting point its coach has at that moment.
    @Test func aBookingTakesItsCoachsMeetingPointAtTheRequest() {
        var draft = CoachDraft.fixture()
        draft.meetingPoint = Self.point
        let coach = Coach.fixture().saving(draft, at: AppConfig.Location.mockCenter)

        #expect(Booking.fixture(coach: coach).meetingPoint == Self.point)
        #expect(Booking.fixture(coach: .fixture()).meetingPoint == nil)
    }

    /// The coach's meeting point fills the field, what is typed is sent trimmed, and a blank one is left out.
    @Test func theMeetingPointGoesFromTheCoachIntoTheDraftAndOutWithTheSave() throws {
        var typed = CoachDraft.fixture()
        typed.meetingPoint = "  \(Self.point) \n"
        let stored = Coach.fixture(id: "u-1").saving(typed, at: AppConfig.Location.mockCenter)
        #expect(stored.meetingPoint == Self.point && typed.matches(stored) && typed.issues.isEmpty)

        var draft = CoachDraft(coach: stored)
        #expect(draft.meetingPoint == Self.point && draft.trimmedMeetingPoint == Self.point)
        let sent = try ContractSamples.jsonObject(of: try #require(SaveCoachPayload(draft: draft)))
        #expect(sent["meetingPoint"] as? String == Self.point && sent.keys.count == 11)

        draft.meetingPoint = "   "
        let cleared = try ContractSamples.jsonObject(of: try #require(SaveCoachPayload(draft: draft)))
        #expect(cleared["meetingPoint"] == nil && cleared.keys.count == 10, "omitted, never null")
        #expect(!draft.matches(stored), "a cleared meeting point is a change the save must land")
        let saved = stored.saving(draft, at: AppConfig.Location.mockCenter)
        #expect(saved.meetingPoint == nil && draft.matches(saved))
        #expect(CoachDraft(coach: saved).meetingPoint.isEmpty && CoachDraft().meetingPoint.isEmpty)
    }

    /// The limit is the backend's, in code points: an emoji counts once, the spaces around the text not at all.
    @Test func theMeetingPointIsHeldToItsLimit() {
        let limit = AppConfig.Coaches.meetingPointLimit
        var draft = CoachDraft.fixture()
        #expect(limit == 120 && AppConfig.Coaches.invitationLimit == 600)

        draft.meetingPoint = "  " + String(repeating: "🎾", count: limit) + "  "
        #expect(draft.issues.isEmpty && draft.meetingPointIssues.isEmpty)
        draft.meetingPoint = String(repeating: "a", count: limit + 1)
        #expect(draft.issues == [.meetingPointTooLong] && draft.meetingPointIssues == [.meetingPointTooLong])
        #expect(draft.areaIssues.isEmpty && draft.venueIssues.isEmpty, "the area's and the venue's issues leave it out")
        #expect(SaveCoachPayload(draft: draft) != nil, "the payload judges nothing: callers ask the draft first")

        draft.area.pickSpot(nil)
        draft.weeklyHours = [.fixture(days: [9])]
        #expect(draft.issues == [.coordinateMissing, .meetingPointTooLong, .hoursInvalid], "in the order the pages ask")
        #expect(CoachWizardStep.owning(.meetingPointTooLong) == .place)
        #expect(AppBranding.Coaches.MeetingPoint.tooLong == AppBranding.Forms.tooLong(limit: limit))
    }

    /// A meeting point is taken only together with a venue: beside none it is neither judged, sent nor stored,
    /// and it counts again once a venue is named.
    @Test func aMeetingPointGoesOnlyWithAVenue() throws {
        var draft = CoachDraft.fixture()
        draft.meetingPoint = Self.point
        draft.venueName = "  "

        let sent = try ContractSamples.jsonObject(of: try #require(SaveCoachPayload(draft: draft)))
        #expect(draft.trimmedMeetingPoint == nil && sent["meetingPoint"] == nil && sent["locationName"] == nil)
        #expect(sent.keys.count == 9 && sent["latitude"] != nil, "the spot alone is the place")
        let stored = Coach.fixture().saving(draft, at: AppConfig.Location.mockCenter)
        #expect(stored.meetingPoint == nil && stored.venueName == nil && draft.matches(stored))

        draft.meetingPoint = String(repeating: "a", count: AppConfig.Coaches.meetingPointLimit + 1)
        #expect(draft.issues.isEmpty, "what is not sent breaks no rule")
        draft.venueName = "Tennisplätze Monbijoupark"
        #expect(draft.issues == [.meetingPointTooLong])
    }

    /// The save replaces the meeting point with the rest and never touches the usual invitation, which has a
    /// route of its own.
    @Test func aSaveKeepsTheUsualInvitationWhichIsSetApart() {
        let coach = Coach.fixture(rating: CoachRating(distribution: [0, 0, 0, 0, 2]), sessionCount: 3)
        let invited = coach.settingInvitationText("Bring water.")
        var draft = CoachDraft.fixture()
        draft.meetingPoint = Self.point

        let saved = invited.saving(draft, at: AppConfig.Location.mockCenter)

        #expect(invited.invitationText == "Bring water." && invited.settingInvitationText(nil) == coach)
        #expect(saved.invitationText == "Bring water." && saved.meetingPoint == Self.point)
        #expect(saved.rating == coach.rating && saved.sessionCount == 3)
        #expect(draft.matches(saved), "the invitation is no part of what a save sends")
    }

    /// The mock world: the caller's own coach has both, three others a meeting point, and a seeded booking
    /// carries its coach's; one approval of the caller's own sessions came with a message.
    @Test func theMockWorldHasMeetingPointsAndAnInvitation() throws {
        let now = MockCoachWorld.start
        let coaches = MockCoachFixtures.coaches(now: now, callerIsCoach: true)
        let own = try #require(coaches[MockCoachFixtures.callerMarker])
        #expect(own.meetingPoint == "Clubhouse door, court 3")
        #expect(own.invitationText == "We meet at the clubhouse door. Bring water and flat shoes.")
        let others = MockCoachFixtures.coachIDs.compactMap { coaches[$0] }
        #expect(others.filter { $0.meetingPoint != nil }.map(\.id)
            == [MockCoachFixtures.martaID, MockCoachFixtures.aylinID, MockCoachFixtures.tomaszID])
        #expect(others.allSatisfy { $0.invitationText == nil })

        let bookings = MockCoachFixtures.bookings(coaches: coaches, now: now, callerIsCoach: true)
        let upcoming = try #require(bookings[MockCoachFixtures.callerUpcomingBookingID])
        #expect(upcoming.meetingPoint == MockCoachFixtures.aylinMeetingPoint && upcoming.status == .approved)
        #expect(bookings[MockCoachFixtures.callerPendingBookingID]?.meetingPoint == MockCoachFixtures.martaMeetingPoint)
        #expect(bookings[MockCoachFixtures.miaSessionID]?.meetingPoint == own.meetingPoint)
        #expect(MockCoachFixtures.seededInvitations == [upcoming.id: MockCoachFixtures.aylinInvitation])
        #expect(upcoming.bookerId == MockCoachFixtures.callerMarker, "the caller is the one who booked it")
    }
}
