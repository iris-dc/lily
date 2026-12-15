import CoreLocation
import EventKit
import Foundation
import Testing
@testable import lily

/// The event the system's editor is opened with is the draft: its title, times and zone always, and its place by
/// name and as a spot only where the draft has one.
@MainActor
struct CalendarEventEditorTests {
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)
    private static let spot = Coordinate(latitude: 52.5183, longitude: 13.3398)

    private func draft(locationName: String?, coordinate: Coordinate?) throws -> CalendarDraft {
        CalendarDraft(title: "Private lesson with Marta Kowalska",
                      locationName: locationName,
                      coordinate: coordinate,
                      start: Self.start,
                      end: Self.start + .hour,
                      timeZone: try #require(TimeZone(identifier: "Europe/Berlin")))
    }

    @Test func aDraftWithoutAPlaceMakesAnEventWithoutOne() throws {
        let bare = try draft(locationName: nil, coordinate: nil)
        let event = CalendarEventEditor.event(from: bare, in: EKEventStore())

        #expect(event.location == nil && event.structuredLocation == nil)
        #expect(event.title == bare.title && event.startDate == bare.start && event.endDate == bare.end)
        #expect(event.timeZone == bare.timeZone)
    }

    @Test func aDraftWithAPlaceMakesAnEventAtItsSpot() throws {
        let placed = try draft(locationName: "Tennis Club Tiergarten", coordinate: Self.spot)
        let event = CalendarEventEditor.event(from: placed, in: EKEventStore())

        #expect(event.location == "Tennis Club Tiergarten" && event.structuredLocation?.title == "Tennis Club Tiergarten")
        let spot = try #require(event.structuredLocation?.geoLocation?.coordinate)
        #expect(spot.latitude == Self.spot.latitude && spot.longitude == Self.spot.longitude)
    }
}
