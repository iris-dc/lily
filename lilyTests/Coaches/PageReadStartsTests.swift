import Foundation
import Testing
@testable import lily

/// A list card's next free start is the backend's hint and may trail a booking just made by up to a minute; a
/// coach's page reads the calendar itself. For that minute the start the page read stands on the card.
@MainActor
struct PageReadStartsTests {
    private static let now = Date(timeIntervalSince1970: 1_800_000_000)
    private static let taken = now.addingTimeInterval(2 * .hour)
    private static let next = now.addingTimeInterval(5 * .hour)

    private func coach(_ id: String, free: Date?) -> Coach {
        Coach.fixture(id: id).read(nextFreeAt: free, includingHours: true)
    }

    @Test func aListAnsweredWithinTheMinuteKeepsTheStartThePageRead() {
        var starts = PageReadStarts()
        starts.note(coach("marta", free: Self.next), at: Self.now)

        let answered = [coach("marta", free: Self.taken), coach("jonas", free: Self.taken)]
        let shown = starts.applied(to: answered, at: Self.now.addingTimeInterval(AppConfig.Coaches.nextFreeHintLifetime - 1))

        #expect(shown.map(\.nextFreeAt) == [Self.next, Self.taken], "only the coach whose page was read")
        #expect(shown[0].id == "marta" && shown[1] == answered[1])
    }

    @Test func aPageThatReadNoFreeStartSaysSoOnTheCardToo() {
        var starts = PageReadStarts()
        starts.note(coach("marta", free: nil), at: Self.now)

        let shown = starts.applied(to: [coach("marta", free: Self.taken)], at: Self.now)

        #expect(shown.map(\.nextFreeAt) == [nil])
    }

    @Test func onceTheHintMayHaveCaughtUpTheListsOwnStartStands() {
        var starts = PageReadStarts()
        starts.note(coach("marta", free: Self.next), at: Self.now)
        let answered = [coach("marta", free: Self.taken)]

        let later = Self.now.addingTimeInterval(AppConfig.Coaches.nextFreeHintLifetime)
        #expect(starts.applied(to: answered, at: later) == answered)
        #expect(starts.applied(to: answered, at: Self.now) == answered, "a read that lapsed is forgotten")
        #expect(AppConfig.Coaches.nextFreeHintLifetime == 60)
    }

    @Test func aResetForgetsEveryRead() {
        var starts = PageReadStarts()
        starts.note(coach("marta", free: Self.next), at: Self.now)
        starts.reset()

        let answered = [coach("marta", free: Self.taken)]
        #expect(starts.applied(to: answered, at: Self.now) == answered)
    }
}
