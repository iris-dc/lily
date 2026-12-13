import Foundation
import Testing
@testable import lily

/// The caller's packs as one source with two sides: each side's loading and staleness, what it exposes for a
/// booking, a write's answer taken in place, and the session's end.
@MainActor
struct MyPacksStoreTests {
    nonisolated static let start = Date(timeIntervalSince1970: 1_800_000_000)
    /// Before the fixtures' own packs were asked for.
    nonisolated static let long = Date(timeIntervalSince1970: 1_798_000_000)

    private let harness = PackHarness()
    private var store: MyPacksStore { harness.store }
    private var repository: FakePackRepository { harness.packs }
    /// How often the popup was raised: every report leaves one line.
    private var reports: Int { harness.logger.count(in: .ui, at: .info, mentioning: "Presenting error") }

    @Test func eachSideLoadsOncePerTTLAndOnItsOwn() async {
        harness.seed(.fixture(id: "old", createdAt: Self.start - .day),
                     .fixture(id: "new", createdAt: Self.start),
                     harness.received("asked"))
        var clock = Self.start
        let store = MyPacksStore(repository: repository,
                                 identity: harness.identity,
                                 changes: harness.changes,
                                 errorCenter: harness.errorCenter,
                                 logger: harness.logger,
                                 now: { clock })
        #expect(store.listState(as: .booker) == .loading && !store.hasLoaded(as: .booker) && store.packs(as: .booker).isEmpty)

        await store.loadIfStale(as: .booker)
        await store.loadIfStale(as: .booker)
        #expect(repository.listedRoles == [.booker] && store.packs(as: .booker).map(\.id) == ["new", "old"], "newest first")
        #expect(store.listState(as: .booker) == .content && store.hasLoaded(as: .booker) && !store.loadFailed(as: .booker))
        #expect(store.listState(as: .coach) == .loading && !store.hasLoaded(as: .coach) && store.packs(as: .coach).isEmpty)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Loaded 2 packs", "booker") == 1)

        await store.loadIfStale(as: .coach)
        #expect(repository.listedRoles == [.booker, .coach] && store.packs(as: .coach).map(\.id) == ["asked"])

        clock += AppConfig.Lists.staleAfter
        await store.loadIfStale(as: .booker)
        #expect(repository.listedRoles == [.booker, .coach, .booker], "the other side waits for its own turn")
    }

    /// A booking or a pack changed anywhere, or another caller, makes a side stale: what a pack has left is
    /// the backend's count.
    @Test func aChangeAnywhereOrAnotherCallerMakesASideStale() async {
        await store.loadIfStale(as: .booker)
        #expect(store.listState(as: .booker) == .empty)

        harness.changes.recordChange()
        await store.loadIfStale(as: .booker)
        #expect(repository.listedRoles.count == 2)

        harness.identity.currentUserID = "someone-else"
        await store.loadIfStale(as: .booker)
        #expect(repository.listedRoles.count == 3)
    }

    @Test func aFailedLoadIsReportedAndKeepsWhatIsShown() async {
        harness.seed(.fixture())
        await store.reload(as: .booker)
        repository.listError = AppError.bookingsUnavailable

        await store.reload(as: .booker)
        #expect(store.loadFailed(as: .booker) && store.packs(as: .booker).count == 1 && store.listState(as: .booker) == .content)
        #expect(!store.loadFailed(as: .coach), "the other side did not fail")
        #expect(harness.errorCenter.current?.error == .bookingsUnavailable && reports == 1)
        #expect(harness.logger.count(in: .coaches, at: .error, mentioning: "packs", "failed") == 1)
    }

    /// A read made for a title, or beside a screen that shows something else, fails quietly however often a
    /// change makes it ask again: logged, shown as failed, and told once by that side's next read that is not
    /// quiet. The other side's reads tell nothing of it.
    @Test func aQuietReadKeepsItsFailureForTheSidesNextReader() async {
        harness.seed(harness.received())
        repository.listError = AppError.bookingsUnavailable

        await store.loadIfStale(as: .booker, quietly: true)
        harness.changes.recordChange()
        await store.reload(as: .booker, quietly: true)
        #expect(repository.listedRoles == [.booker, .booker] && store.loadFailed(as: .booker))
        #expect(harness.errorCenter.current == nil && reports == 0, "no popup, at any change")
        #expect(harness.logger.count(in: .coaches, at: .error, mentioning: "packs asked for", "failed") == 2)

        repository.listError = nil
        await store.loadIfStale(as: .coach)
        #expect(store.packs(as: .coach).count == 1 && reports == 0, "the other side has nothing to tell")

        await store.loadIfStale(as: .booker)
        #expect(harness.errorCenter.current?.error == .bookingsUnavailable && reports == 1)
        await store.loadIfStale(as: .booker)
        #expect(repository.listedRoles == [.booker, .booker, .coach] && reports == 1, "told once, while it waits to ask again")
    }

    /// A quiet read that answers leaves nothing to tell the next reader.
    @Test func aQuietReadThatAnswersLeavesNothingToTell() async {
        repository.listError = AppError.network
        await store.loadIfStale(as: .booker, quietly: true)
        repository.listError = nil
        harness.changes.recordChange()

        await store.loadIfStale(as: .booker, quietly: true)
        await store.loadIfStale(as: .booker)

        #expect(repository.listedRoles == [.booker, .booker] && !store.loadFailed(as: .booker))
        #expect(harness.errorCenter.current == nil && reports == 0)
    }

    @Test func aGuestHasNoPacksAndIsAskedNothing() async {
        harness.seed(.fixture(), harness.received())
        await store.reload(as: .booker)
        await store.reload(as: .coach)
        harness.identity.currentUserID = nil

        await store.loadIfStale(as: .booker)
        await store.reload(as: .coach)
        #expect(store.packs(as: .booker).isEmpty && store.packs(as: .coach).isEmpty && repository.listedRoles.count == 2)
        #expect(!store.hasLoaded(as: .booker) && !store.hasLoaded(as: .coach))
    }

    /// Someone who is no coach has no packs on that side: an answer, shown as an empty list, with no popup.
    @Test func someoneWhoIsNoCoachHasNoPacksOnTheCoachsSide() async {
        repository.listError = AppError.coachNotFound

        await store.loadIfStale(as: .coach)
        #expect(store.hasLoaded(as: .coach) && store.listState(as: .coach) == .empty && harness.errorCenter.current == nil)

        await store.reload(as: .booker)
        #expect(store.loadFailed(as: .booker) && harness.errorCenter.current?.error == .coachNotFound, "a failure on the other")
    }

    /// A side this build cannot name holds nothing and asks nothing.
    @Test func anUnnamedSideHoldsNothing() async {
        let side = BookingRole.unknown("operator")
        await store.loadIfStale(as: side)
        await store.reload(as: side)

        #expect(repository.listedRoles.isEmpty && store.packs(as: side).isEmpty)
        #expect(!store.hasLoaded(as: side) && !store.isLoading(as: side) && !store.loadFailed(as: side))
    }

    /// A write's answer takes its pack's place on the side the caller holds it, or stands where its age belongs,
    /// and the side stays fresh for that one change.
    @Test func aWritesAnswerIsTakenInPlaceOnItsSide() async {
        let older = SessionPack.fixture(id: "p-1", createdAt: Self.start)
        let newer = SessionPack.fixture(id: "p-3", createdAt: Self.start + 2 * .hour)
        harness.seed(older, newer)
        await store.loadIfStale(as: .booker)

        store.apply(.fixture(id: "p-2", createdAt: Self.start + .hour))
        store.apply(older.approving(at: Self.start + .day))
        #expect(store.packs(as: .booker).map(\.id) == ["p-3", "p-2", "p-1"] && store.pack(id: "p-1")?.status == .active)
        #expect(harness.changes.version == 2, "sibling screens learn of each")
        await store.loadIfStale(as: .booker)
        #expect(repository.listedRoles == [.booker], "the side shows its own answers already")

        let asked = harness.received("p-9")
        store.apply(asked)
        #expect(store.packs(as: .coach) == [asked] && store.pack(id: "p-9") == asked && store.pack(id: "nope") == nil)
        #expect(store.packs(as: .booker).count == 3 && harness.changes.version == 3)
        await store.loadIfStale(as: .booker)
        #expect(repository.listedRoles == [.booker, .booker], "a pack changed on the other side: this one reads again")
    }

    /// Two packs asked for at one instant stand in the order of their ids, as the backend lists them, whether
    /// they were loaded or answered by a write.
    @Test func packsOfOneInstantStandInTheOrderOfTheirIds() async {
        harness.seed(.fixture(id: "p-c", createdAt: Self.start), .fixture(id: "p-a", createdAt: Self.start))
        await store.loadIfStale(as: .booker)
        #expect(store.packs(as: .booker).map { $0.id } == ["p-a", "p-c"])

        store.apply(.fixture(id: "p-b", createdAt: Self.start))
        store.apply(.fixture(id: "p-new", createdAt: Self.start + .hour))
        #expect(store.packs(as: .booker).map { $0.id } == ["p-new", "p-a", "p-b", "p-c"])
    }

    /// A pack the caller is no party to is left out, and nothing is recorded.
    @Test func aStrangersPackIsLeftOut() {
        store.apply(.fixture(coach: .fixture(id: "coach-2"), bookerId: "u-piotr"))
        #expect(store.packs(as: .booker).isEmpty && store.packs(as: .coach).isEmpty && harness.changes.version == 0)
    }

    /// An answer taken while another change is still unread does not hide that change.
    @Test func anAnswerDoesNotMarkASideFreshOverAChangeItNeverLoaded() async {
        await store.loadIfStale(as: .booker)
        harness.changes.recordChange()
        store.apply(.fixture())

        await store.loadIfStale(as: .booker)
        #expect(repository.listedRoles == [.booker, .booker])
    }

    /// The pack a session of a coach's offer is booked from: approved, with a session left, the oldest first.
    /// One that was closed with sessions left gives none, however old it is.
    @Test func theBookablePackIsTheOldestWithASessionLeft() async {
        let lesson = Coach.fixture().offers[0].id
        let other = Coach.fixture(id: "coach-2")
        let oldest = SessionPack.fixture(id: "closed", createdAt: Self.long - .day).approving(at: Self.long)
        harness.seed(.fixture(id: "waiting"),
                     .active(id: "used-up", used: 5),
                     SessionPack.active(id: "newer", used: 1),
                     SessionPack.fixture(id: "older", createdAt: Self.long).approving(at: Self.long + .hour).counting(used: 4),
                     oldest.counting(used: 1).closing(by: .coach, at: Self.long + .hour),
                     SessionPack.active(id: "elsewhere", coach: other))
        await store.loadIfStale(as: .booker)

        #expect(store.bookablePack(coachID: "coach-1", offerID: lesson)?.id == "older")
        #expect(store.bookablePack(coachID: "coach-2", offerID: lesson)?.id == "elsewhere")
        #expect(store.bookablePack(coachID: "coach-1", offerID: "another-offer") == nil)
        #expect(store.bookablePack(coachID: "coach-3", offerID: lesson) == nil)
    }

    @Test func theSessionsEndClearsBothSides() async {
        harness.seed(.fixture(), harness.received())
        await store.loadIfStale(as: .booker)
        await store.loadIfStale(as: .coach)
        #expect(store.packs(as: .booker).count == 1 && store.packs(as: .coach).count == 1)

        store.sessionDidEnd()
        #expect(store.packs(as: .booker).isEmpty && store.packs(as: .coach).isEmpty)
        #expect(!store.hasLoaded(as: .booker) && !store.hasLoaded(as: .coach) && store.listState(as: .booker) == .loading)
        #expect(harness.logger.count(in: .cache, at: .debug, mentioning: "Packs cleared on sign-out") == 1)

        await store.loadIfStale(as: .booker)
        #expect(repository.listedRoles == [.booker, .coach, .booker], "the next load asks again")
    }
}
