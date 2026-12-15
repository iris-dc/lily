import Foundation
import Testing
@testable import lily

/// What stands under "To answer" on the Coaching pane: the requests for a pack are drawn by their own read
/// whatever the bookings' came to, the heading counts exactly what is drawn, and that nothing waits is said only
/// once both lists answered.
@MainActor
struct CoachingToAnswerTests {
    /// Tuesday 8 December 2026, noon in Berlin.
    nonisolated private static let now = CoachTime.instant("2026-12-08", "12:00")
    private static let own = Coach.fixture(id: TestFixtures.user.id)

    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CoachTime.berlin
        calendar.firstWeekday = 2
        return calendar
    }

    /// An hour's lesson Piotr asked the caller's coach for: waiting, or approved the day before.
    private func booking(_ id: String, _ day: String, approved: Bool = false) -> Booking {
        let request = Booking.fixture(id: id,
                                      coach: Self.own,
                                      bookerId: "u-piotr",
                                      bookerName: "Piotr",
                                      startsAt: CoachTime.instant(day, "18:00"))
        return approved ? request.approving(at: Self.now - .day) : request
    }

    private func agenda(_ bookings: [Booking] = []) -> CoachingAgenda {
        CoachingAgenda(bookings: bookings, now: Self.now, calendar: Self.calendar)
    }

    /// A pack of five lessons Sara asked the caller's coach for, which waits for the coach's answer.
    private func packs(_ ids: String...) -> CoachingPacks {
        CoachingPacks(packs: ids.map { SessionPack.fixture(id: $0, coach: Self.own, bookerId: "u-sara", bookerName: "Sara") })
    }

    /// The bookings could not be read, or have not answered yet: their own state stands first, and the pack
    /// that is counted is drawn under it.
    @Test func aPackRequestIsDrawnWhateverTheBookingsReadCameTo() {
        let states: [(bookings: ListState, lead: CoachingToAnswer.Lead)] = [(.failed, .failed), (.loading, .waiting)]
        for state in states {
            let asked = packs("pack-sara")
            let block = CoachingToAnswer(agenda: agenda(), packs: asked, bookings: state.bookings, packsAnswered: true)

            #expect(block.lead == state.lead, "the bookings keep their own state: \(state.bookings)")
            #expect(block.packRequests.map(\.id) == ["pack-sara"] && block.count == 1, "counted and drawn: \(state.bookings)")
            #expect(block.requests.isEmpty && block.proposals.isEmpty)
        }
    }

    /// With both lists read the block holds the requests for a session, then the ones for a pack, then the
    /// proposed times, and the heading counts each once.
    @Test func theHeadingCountsEveryCardAndRowUnderIt() {
        let request = booking("piotr", "2026-12-09")
        let moved = booking("felix", "2026-12-10", approved: true).proposed(by: .booker)
        let own = booking("own", "2026-12-11", approved: true).proposed(by: .coach)
        let read = agenda([request, moved, own])

        let block = CoachingToAnswer(agenda: read, packs: packs("pack-sara", "pack-mia"), bookings: .content, packsAnswered: true)

        #expect(block.lead == nil && block.requests == [request] && block.proposals == [moved])
        #expect(block.packRequests.count == 2 && block.count == 4)
        #expect(block.count == read.toAnswerCount + 2, "the bookings' count and the packs', nothing twice")
    }

    /// The cards under the heading are keyed by what they are about: a request that is answered leaves the
    /// key, which is what its card's leaving is animated on, and the same things in the same places are the
    /// same key.
    @Test func theCardsChangeWhenSomethingIsAnsweredAndNotOtherwise() {
        let request = booking("piotr", "2026-12-09")
        let moved = booking("felix", "2026-12-10", approved: true).proposed(by: .booker)
        let asked = packs("pack-sara")
        let block = CoachingToAnswer(agenda: agenda([request, moved]), packs: asked, bookings: .content, packsAnswered: true)
        #expect(block.cards == [["piotr"], ["pack-sara"], ["felix"]])

        let declined = agenda([request.declining(at: Self.now), moved])
        let answered = CoachingToAnswer(agenda: declined, packs: asked, bookings: .content, packsAnswered: true)
        #expect(answered.cards == [[], ["pack-sara"], ["felix"]] && answered.cards != block.cards)

        let again = CoachingToAnswer(agenda: agenda([request, moved]), packs: asked, bookings: .loading, packsAnswered: false)
        #expect(again.cards == block.cards, "how the reads stand moves no card")
    }

    /// That nothing waits is one quiet line, said once both lists answered and neither holds anything: not
    /// while the packs are still out, and never beside a card.
    @Test func nothingToAnswerIsSaidOnlyOnceBothListsAnswered() {
        let confirmed = agenda([booking("mia", "2026-12-12", approved: true)])

        let settled = CoachingToAnswer(agenda: confirmed, packs: packs(), bookings: .content, packsAnswered: true)
        #expect(settled.lead == .nothing && settled.count < 1)
        let never = CoachingToAnswer(agenda: agenda(), packs: packs(), bookings: .empty, packsAnswered: true)
        #expect(never.lead == .nothing, "a coach with no booking at all reads the same")

        let waiting = CoachingToAnswer(agenda: confirmed, packs: packs(), bookings: .content, packsAnswered: false)
        #expect(waiting.lead == nil && waiting.count < 1, "the packs may still bring a request")
        let asked = CoachingToAnswer(agenda: confirmed, packs: packs("pack-sara"), bookings: .content, packsAnswered: true)
        #expect(asked.lead == nil && asked.count == 1, "a pack waits: nothing says otherwise")
    }
}
