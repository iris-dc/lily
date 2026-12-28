import Foundation

#if DEBUG
/// The `-mock-shared-venue` fixtures: two more games on the spot of "Sunrise yoga", so its pin stands for three
/// and the pages of its panel can be walked.
nonisolated extension MockEventFixtures {
    static func sharedVenueEvents(now: Date) -> [SportEvent] {
        let venue = EventLocation(name: "Tempelhofer Feld", coordinate: .aroundMockCenter(lat: -1.0, lon: 0.1))
        return [SportEvent(id: "mock-event-shared-venue-0",
                           title: "Airfield intervals",
                           type: .running,
                           startsAt: now.addingTimeInterval(sharedVenueFirstStartHours * .hour),
                           location: venue,
                           capacity: nil,
                           participantCount: 4,
                           hostName: "Aiko",
                           description: "Six times 800 metres on the old runway, with easy laps between."),
                SportEvent(id: "mock-event-shared-venue-1",
                           title: "Kickabout on the field",
                           type: .football,
                           startsAt: now.addingTimeInterval(sharedVenueSecondStartHours * .hour),
                           location: venue,
                           capacity: 14,
                           participantCount: 9,
                           hostName: "Marta")]
    }

    private static let sharedVenueFirstStartHours = 30.0
    private static let sharedVenueSecondStartHours = 37.0
}
#endif
