import Foundation
import Testing
@testable import lily

/// When a screen's copy is owed a read: a change recorded since, the app away since, or the copy grown old.
struct ReadStampTests {
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)

    private func stamp(version: Int = 3, stay: Int = 1, after seconds: TimeInterval = 0) -> ReadStamp {
        ReadStamp(version: version, stay: stay, at: Self.start.addingTimeInterval(seconds))
    }

    @Test func aCopyStandsWhileNothingMovedAndItIsYoung() {
        #expect(stamp().staleness(at: stamp()) == nil)
        #expect(stamp().staleness(at: stamp(after: AppConfig.Lists.staleAfter - 1)) == nil)
    }

    @Test func aChangeRecordedSinceOwesARead() {
        #expect(stamp().staleness(at: stamp(version: 4)) == "changed elsewhere")
    }

    @Test func aStayInTheBackgroundSinceOwesARead() {
        #expect(stamp().staleness(at: stamp(stay: 2)) == "read before the app's last return")
    }

    @Test func aCopyAtTheListsTTLOwesARead() {
        #expect(stamp().staleness(at: stamp(after: AppConfig.Lists.staleAfter)) == "older than TTL")
        #expect(stamp().staleness(at: stamp(after: 5), staleAfter: 5) == "older than TTL")
        #expect(stamp().staleness(at: stamp(after: 4), staleAfter: 5) == nil)
    }

    /// The reason named is the first that holds, a change before a stay before age.
    @Test func theFirstReasonIsNamed() {
        let later = stamp(version: 4, stay: 2, after: 600)
        #expect(stamp().staleness(at: later) == "changed elsewhere")
        #expect(stamp(version: 4).staleness(at: later) == "read before the app's last return")
        #expect(stamp(version: 4, stay: 2).staleness(at: later) == "older than TTL")
    }
}
