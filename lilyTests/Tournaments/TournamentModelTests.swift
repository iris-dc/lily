import Foundation
import Testing
@testable import lily

struct TournamentModelTests {
    @Test func isNearlyFullFollowsTheFillRatio() {
        let nearlyFull = Tournament.fixture(maxEntries: 8, entryCount: 6)
        #expect(nearlyFull.isNearlyFull)
        #expect(!nearlyFull.isFull)

        let full = Tournament.fixture(maxEntries: 8, entryCount: 8)
        #expect(full.isFull)
        #expect(!full.isNearlyFull)

        let open = Tournament.fixture(maxEntries: 8, entryCount: 2)
        #expect(!open.isFull)
        #expect(!open.isNearlyFull)

        let noField = Tournament.fixture(maxEntries: 0, entryCount: 0)
        #expect(noField.isFull)
        #expect(!noField.isNearlyFull)
    }

    /// The deadline's line says "closes" only while the deadline lies ahead; once it passed it says "closed".
    @Test func theDeadlineCaptionFollowsTheClock() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let copy = AppBranding.Tournaments.self
        let ahead = Tournament.fixture(registrationClosesAt: now.addingTimeInterval(3_600))
        let passed = Tournament.fixture(registrationClosesAt: now.addingTimeInterval(-3_600))

        #expect(ahead.deadlineCaption(now: now) == copy.registrationCloses)
        #expect(passed.deadlineCaption(now: now) == copy.registrationClosed)
        #expect(passed.deadlineCaption(now: now.addingTimeInterval(-7_200)) == copy.registrationCloses)
        #expect(copy.registrationCloses != copy.registrationClosed)
    }

    /// A tournament called off before its start draws no matches, ever: its empty segments say it was cancelled,
    /// not that the organiser will start it.
    @Test func anEmptySegmentOfACancelledTournamentSaysSo() {
        let copy = AppBranding.Tournaments.self
        for section in TournamentDetailSection.allCases {
            #expect(section.emptyMessage(for: .fixture(status: .cancelled)) == copy.cancelledNotice)
            #expect(section.emptyMessage(for: .fixture()) == copy.notStarted)
            #expect(section.emptyMessage(for: .fixture(status: .inProgress)) == copy.notStarted)
        }
    }
}
