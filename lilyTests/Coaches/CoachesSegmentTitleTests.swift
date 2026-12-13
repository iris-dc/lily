import Foundation
import Testing
@testable import lily

/// A pane's title in the Coaches root's picker: its name, and after it the number of things that wait on the pane
/// for the caller's answer, since a segmented picker takes text alone.
@MainActor
struct CoachesSegmentTitleTests {
    @Test func aPaneWithNothingWaitingKeepsItsName() {
        for segment in CoachesSegment.allCases {
            #expect(segment.title(waiting: 0) == segment.title, "\(segment)")
        }
        #expect(CoachesSegment.coaching.title(waiting: -1) == "Coaching")
    }

    /// The count follows the name, so the name stays the title's start for anything that finds a pane by it.
    @Test func whatWaitsOnAPaneIsCountedAfterItsName() {
        #expect(CoachesSegment.coaching.title(waiting: 2) == "Coaching · 2")
        #expect(CoachesSegment.mySessions.title(waiting: 11) == "My sessions · 11")
        for segment in CoachesSegment.allCases {
            #expect(segment.title(waiting: 1).hasPrefix(segment.title), "\(segment)")
        }
    }
}
