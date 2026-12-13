import Foundation
import Testing
@testable import lily

/// The numbers in the Coaches root's pane titles: what waits for the caller's answer on My sessions and on
/// Coaching, read off the caller's bookings, the Coaching pane's own list and the coach's side of the caller's
/// packs, with nothing asked for a count. One scripted boundary answers both lists of bookings here, so who
/// proposed a time says which pane it waits on: the coach's proposal on My sessions, the client's on Coaching.
@MainActor
struct CoachPaneCountsTests {
    private typealias Harness = CoachingDashboardHarness

    private let harness = Harness()
    private var repository: FakeBookingRepository { harness.repository }
    private var store: MyBookingsStore { harness.coaching.myBookings }

    private func makeCounts(over coaching: CoachingDashboardViewModel) -> CoachPaneCounts {
        CoachPaneCounts(bookings: store, coaching: coaching, packs: harness.packs)
    }

    /// What waits on each pane at the moment the harness's clock is at, as the root's minute names it.
    private func waiting(_ counts: CoachPaneCounts) -> [Int] {
        CoachesSegment.allCases.map { counts.waiting(on: $0, at: harness.clock.now) }
    }

    /// Stores a confirmed lesson on the Saturday after the clock's Sunday, for which `side` proposed the day after.
    private func seedProposal(_ id: String, at time: String, by side: BookingRole) {
        let session = harness.seed(id, "2026-12-12", time, approved: true)
        repository.stored[id] = session.proposed(by: side)
    }

    private func titles(_ counts: CoachPaneCounts) -> [String] {
        CoachesSegment.allCases.map { counts.title(of: $0, at: harness.clock.now) }
    }

    /// Sessions nobody proposed anything for wait for nobody: every pane keeps its name.
    @Test func withNothingToAnswerEveryPaneKeepsItsName() async {
        harness.seed("mia", "2026-12-12", "10:00", approved: true)
        let coaching = harness.makeViewModel()
        let counts = makeCounts(over: coaching)

        await store.loadIfStale()
        await coaching.preload()

        #expect(waiting(counts) == [0, 0, 0])
        #expect(titles(counts) == ["Find", "My sessions", "Coaching"])
    }

    /// My sessions counts the new times the caller's coaches proposed; Coaching counts the requests and the new
    /// times clients proposed. Find counts nothing.
    @Test func eachPaneCountsWhatWaitsForTheCallerOnIt() async {
        seedProposal("marta", at: "12:00", by: .coach)
        harness.seed("piotr", "2026-12-08", "18:00")
        let coaching = harness.makeViewModel()
        let counts = makeCounts(over: coaching)
        await store.loadIfStale()
        await coaching.preload()
        #expect(titles(counts) == ["Find", "My sessions · 1", "Coaching · 1"], "one new time to answer, one request")

        seedProposal("aylin", at: "09:00", by: .coach)
        seedProposal("felix", at: "15:00", by: .booker)
        seedProposal("sara", at: "17:00", by: .booker)
        await store.reload()
        await coaching.reload()

        #expect(waiting(counts) == [0, 2, 3])
        #expect(titles(counts) == ["Find", "My sessions · 2", "Coaching · 3"])
    }

    /// The numbers are read off what is held: before the lists answered they are none, the count sends no
    /// request of its own, and a proposed time lapses at the moment the root names with nothing read.
    @Test func aCountIsReadOffTheListsThatAreHeldAndAsksTheBackendNothing() async {
        seedProposal("marta", at: "12:00", by: .coach)
        seedProposal("felix", at: "15:00", by: .booker)
        let coaching = harness.makeViewModel()
        let counts = makeCounts(over: coaching)
        #expect(titles(counts) == ["Find", "My sessions", "Coaching"] && repository.listedRoles.isEmpty, "nothing read yet")

        await store.loadIfStale()
        await coaching.preload()
        #expect(repository.listedRoles == [.booker, .coach], "the store's read and the pane's, each once")
        #expect(titles(counts) == ["Find", "My sessions · 1", "Coaching · 1"])
        #expect(repository.listedRoles.count == 2 && harness.presentedError == nil, "reading a count asks nothing")

        harness.clock.now = CoachTime.instant("2026-12-12", "12:00")
        #expect(titles(counts) == ["Find", "My sessions", "Coaching · 1"], "Marta's session began: nothing left to answer")
        harness.clock.now = CoachTime.instant("2026-12-12", "15:00")
        #expect(titles(counts) == ["Find", "My sessions", "Coaching"] && repository.listedRoles.count == 2)
    }

    /// A title counts at the moment the root names, the minute the Coaching pane is drawn at, whatever the
    /// device's clock says by then: the title and the heading under it show one number, and a request leaves
    /// both at the minute of its start.
    @Test func aTitleCountsAtTheMinuteThePaneIsDrawnAt() async {
        harness.seed("piotr", "2026-12-08", "18:00")
        seedProposal("felix", at: "15:00", by: .booker)
        let coaching = harness.makeViewModel()
        let counts = makeCounts(over: coaching)
        await coaching.preload()
        let start = CoachTime.instant("2026-12-08", "18:00")
        harness.clock.now = start + 30

        for moment in [start - .minute, start] {
            #expect(counts.waiting(on: .coaching, at: moment) == coaching.agenda(at: moment).toAnswerCount)
        }
        #expect(counts.title(of: .coaching, at: start - .minute) == "Coaching · 2", "still the minute before its start")
        #expect(counts.title(of: .coaching, at: start) == "Coaching · 1", "the request left with its start")
    }

    /// A pack asked of the coach waits on Coaching beside the requests and the proposed times, counted once the
    /// coach's side of the packs has answered; answered, it counts no more. The packs the caller asked their own
    /// coaches for wait for those coaches, and count on no pane.
    @Test func thePacksAskedOfTheCoachCountOnCoaching() async {
        harness.seed("piotr", "2026-12-08", "18:00")
        seedProposal("felix", at: "15:00", by: .booker)
        let asked = harness.seedPackRequest("pack-piotr")
        harness.packRepository.stored["pack-own"] = SessionPack.fixture(id: "pack-own")
        let coaching = harness.makeViewModel()
        let counts = makeCounts(over: coaching)
        await coaching.preload()
        #expect(titles(counts) == ["Find", "My sessions", "Coaching · 2"], "the packs have not answered yet")

        await harness.packs.loadIfStale(as: .coach)
        await harness.packs.loadIfStale(as: .booker)
        #expect(waiting(counts) == [0, 0, 3] && titles(counts) == ["Find", "My sessions", "Coaching · 3"])
        #expect(harness.packs.packs(as: .booker).map(\.id) == ["pack-own"], "the caller's own request counts nowhere")

        harness.packs.apply(asked.approving(at: harness.clock.now))
        #expect(titles(counts) == ["Find", "My sessions", "Coaching · 2"], "an approved pack is nothing to answer")
        #expect(harness.presentedError == nil)
    }

    /// The count of packs is read off what the store holds: reading it asks neither boundary anything, and a
    /// guest's packs, cleared, count none.
    @Test func aCountOfPacksIsReadOffTheStoreAndAsksNothing() async {
        harness.seedPackRequest("pack-piotr")
        let coaching = harness.makeViewModel()
        let counts = makeCounts(over: coaching)
        #expect(titles(counts) == ["Find", "My sessions", "Coaching"] && harness.packRepository.listedRoles.isEmpty)

        await harness.packs.loadIfStale(as: .coach)
        #expect(titles(counts) == ["Find", "My sessions", "Coaching · 1"] && waiting(counts) == [0, 0, 1])
        #expect(harness.packRepository.listedRoles == [.coach], "the store's one read; a count asks nothing")
        #expect(repository.listedRoles.isEmpty, "and no bookings were read for it")

        harness.coaching.identity.currentUserID = nil
        await harness.packs.loadIfStale(as: .coach)
        #expect(titles(counts) == ["Find", "My sessions", "Coaching"], "a guest's packs are cleared")
    }

    /// A list that could not be read counts nothing, and a guest's is cleared, so no number of the caller
    /// before stays in a title.
    @Test func aListThatFailedAndAGuestsCountNothing() async {
        seedProposal("marta", at: "12:00", by: .coach)
        seedProposal("felix", at: "15:00", by: .booker)
        let coaching = harness.makeViewModel()
        let counts = makeCounts(over: coaching)

        repository.listError = AppError.bookingsUnavailable
        await coaching.preload()
        #expect(titles(counts) == ["Find", "My sessions", "Coaching"])
        #expect(harness.presentedError == nil, "the read for a title is quiet")

        repository.listError = nil
        await store.reload()
        await coaching.reload()
        #expect(titles(counts) == ["Find", "My sessions · 1", "Coaching · 1"])

        harness.coaching.identity.currentUserID = nil
        await store.loadIfStale()
        await coaching.preload()
        #expect(titles(counts) == ["Find", "My sessions", "Coaching"], "a guest has nothing to answer")
    }
}
