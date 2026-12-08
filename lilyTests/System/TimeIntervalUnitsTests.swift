import Foundation
import Testing
@testable import lily

struct TimeIntervalUnitsTests {
    /// Every fixture date is built from these; a slip in any would shift them all silently.
    @Test func minuteHourAndDayAreTheirSecondCounts() {
        #expect(TimeInterval.minute == 60)
        #expect(TimeInterval.hour == 3600)
        #expect(TimeInterval.day == 24 * TimeInterval.hour)
    }
}
