import Foundation
import Testing
@testable import lily

/// A draft as the coach it would make, which the become-a-coach flow's last look draws with the views a player
/// will see: what the draft sets as a save would store it, nobody's review yet, and the next free start its
/// general hours give by the backend's slot rule.
@MainActor
struct CoachDraftPreviewTests {
    /// A Monday morning in the draft's zone.
    private let now = CoachTime.instant("2026-12-07", "08:00")

    @Test func theDraftIsDrawnAsASaveWouldStoreIt() throws {
        var draft = CoachDraft.fixture()
        draft.displayName = "  Ada Lovelace "
        draft.headline = " Club coach for adults "
        draft.venueName = " Tennisplätze Monbijoupark "
        draft.offers = [.fixture(name: " Lesson ", euros: 40), .fixture(id: "0c0ac4e5-0000-4000-8000-000000000002", euros: nil)]

        let coach = try #require(draft.preview(at: now))

        #expect(coach.id == AppConfig.Coaches.draftPreviewID && coach.displayName == "Ada Lovelace")
        #expect(coach.headline == "Club coach for adults" && coach.about == "Beginners welcome." && coach.types == [.tennis])
        #expect(coach.venue == EventLocation(name: "Tennisplätze Monbijoupark", coordinate: AppConfig.Location.mockCenter))
        #expect(coach.offers == draft.trimmedOffers && coach.offers.first?.name == "Lesson")
        #expect(coach.timeZone == "Europe/Berlin" && coach.listed && coach.createdAt == now)
        #expect(coach.weeklyHours == draft.weeklyHours && coach.availableDays == [1, 2, 3, 4, 5])
    }

    /// A coach who names no venue is drawn without one, at the spot they are found by as a save keeps it.
    @Test func aDraftWithoutAVenueIsDrawnWithItsAreaAlone() throws {
        var draft = CoachDraft.fixture()
        draft.venueName = "  "
        draft.meetingPoint = "Clubhouse door"

        let coach = try #require(draft.preview(at: now))

        #expect(coach.venue == nil && coach.venueName == nil && coach.locationName == nil && coach.meetingPoint == nil)
        #expect(coach.coordinate == Coordinate(latitude: 52.52, longitude: 13.41), "the centre of an area")
        #expect(coach.shownDistance(from: AppConfig.Location.mockCenter)?.value == 1_000, "the distance goes by the area")
    }

    /// The card says what Find will say of a coach nobody has booked or reviewed yet.
    @Test func theCoachIsNewWithTheNextFreeStartTheGeneralHoursGive() throws {
        let coach = try #require(CoachDraft.fixture().preview(at: now))

        #expect(coach.isNew && coach.rating == .none && coach.sessionCount == 0)
        #expect(coach.nextFreeAt == CoachTime.instant("2026-12-07", "17:00"), "weekday evenings: this evening")
        let calendar = SlotCalendar(zone: CoachTime.berlin, weeklyHours: [.fixture()], overrides: [:])
        #expect(coach.nextFreeAt == calendar.nextFree(minutes: 60, now: now), "by the rule the backend judges by")
    }

    /// The start is the shortest offer's, as on the backend, and never sooner than the lead time allows.
    @Test func theNextFreeStartIsTheShortestOffersAndKeepsTheLeadTime() throws {
        var draft = CoachDraft.fixture()
        draft.offers = [.fixture(name: "Long", minutes: 240), .fixture(id: "0c0ac4e5-0000-4000-8000-000000000002", minutes: 30)]
        let inTheEvening = CoachTime.instant("2026-12-07", "20:15")

        let coach = try #require(draft.preview(at: inTheEvening))

        #expect(coach.nextFreeAt == CoachTime.instant("2026-12-08", "17:00"), "tonight's last start is too soon")
        let early = try #require(draft.preview(at: CoachTime.instant("2026-12-07", "19:00")))
        #expect(early.nextFreeAt == CoachTime.instant("2026-12-07", "20:00"), "half an hour still fits tonight")
    }

    @Test func aDraftWithoutHoursOrPausedHasNoFreeStart() throws {
        var withoutHours = CoachDraft.fixture()
        withoutHours.weeklyHours = []
        var paused = CoachDraft.fixture()
        paused.listed = false

        let quiet = try #require(withoutHours.preview(at: now))
        let resting = try #require(paused.preview(at: now))

        #expect(quiet.nextFreeAt == nil && resting.nextFreeAt == nil)
        #expect(quiet.nextFreeLine(now: now) == AppBranding.Coaches.Find.noFreeTime)
    }

    /// A coach stands somewhere: without a spot there is nothing to draw yet.
    @Test func aDraftWithoutASpotMakesNoCoach() {
        #expect(CoachDraft.fixture(coordinate: nil).preview(at: now) == nil)
    }
}
