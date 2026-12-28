import Foundation
import Testing
@testable import lily

/// The caller's own coach as one source: whether there is one, the snapshot behind the first frame, and its writes.
@MainActor
struct MyCoachStoreTests {
    private let harness = CoachHarness()
    private var repository: FakeMyCoachRepository { harness.ownCoach }
    private let own = Coach.fixture(id: TestFixtures.user.id, weeklyHours: [.fixture()])
    private let day = CoachTime.day("2026-12-09")

    @Test func noCoachIsAnAnswerNotAFailure() async {
        let store = harness.makeMyCoachStore()
        #expect(!store.isCoach && !store.hasLoaded)

        await store.loadIfStale()
        #expect(!store.isCoach && store.coach == nil && store.hasLoaded && !store.loadFailed)
        #expect(harness.errorCenter.current == nil)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "no coach") == 1)
    }

    /// The last answer is the next launch's first frame, so the Coaching segment is there before the load answers;
    /// "no coach" is kept too, and the load still decides.
    @Test func theSnapshotIsTheFirstFrameAndTheLoadDecides() async {
        repository.stored = own
        await harness.makeMyCoachStore().loadIfStale()
        #expect(harness.snapshots.storedFiles == ["coach-mine.u-1.json"])

        repository.stored = nil
        let next = harness.makeMyCoachStore()
        #expect(next.isCoach && next.coach == own && !next.hasLoaded, "the snapshot, before any answer")
        await next.loadIfStale()
        #expect(!next.isCoach && next.hasLoaded)
        #expect(!harness.makeMyCoachStore().isCoach, "the answer replaced the snapshot")
    }

    /// A user who signs in after launch finds their own snapshot for the frames the load takes, never another user's.
    @Test func theSnapshotIsTheCallersOwn() async {
        repository.stored = own
        await harness.makeMyCoachStore().loadIfStale()
        harness.identity.currentUserID = nil
        let store = harness.makeMyCoachStore()
        #expect(!store.isCoach, "a guest has none")

        repository.holdsRequests = true
        harness.identity.currentUserID = "someone-else"
        let theirLoad = Task { await store.loadIfStale() }
        await settle { repository.isHolding }
        #expect(!store.isCoach, "another user's snapshot is not theirs")
        repository.releaseRequests()
        await theirLoad.value
        store.sessionDidEnd()

        repository.holdsRequests = true
        harness.identity.currentUserID = TestFixtures.user.id
        let ownLoad = Task { await store.loadIfStale() }
        await settle { repository.isHolding }
        #expect(store.isCoach && !store.hasLoaded, "their own snapshot shows while the load is out")
        repository.releaseRequests()
        await ownLoad.value
    }

    @Test func aFailedLoadIsReportedAndKeepsTheCoach() async {
        repository.stored = own
        let store = harness.makeMyCoachStore()
        await store.loadIfStale()
        repository.loadError = AppError.coachesUnavailable

        await store.reload()
        #expect(store.isCoach && store.loadFailed && harness.errorCenter.current?.error == .coachesUnavailable)
    }

    /// A read made beside a screen that tells its own failures reports nothing, also when it asks again inside
    /// the wait after a failure; the next reader that is not quiet is told, once.
    @Test func aQuietReadReportsNothingAndAQuietReloadAsksInsideTheWait() async {
        repository.loadError = AppError.coachesUnavailable
        let store = harness.makeMyCoachStore()

        await store.loadIfStale(quietly: true)
        await store.loadIfStale(quietly: true)
        #expect(repository.loadCount == 1 && store.loadFailed && !store.hasLoaded, "the wait after a failure")
        await store.reload(quietly: true)
        #expect(repository.loadCount == 2 && harness.errorCenter.current == nil, "asked again, and nothing reported")

        await store.loadIfStale()
        #expect(repository.loadCount == 2 && harness.errorCenter.current?.error == .coachesUnavailable)
        #expect(harness.logger.count(in: .ui, at: .info, mentioning: "Presenting error") == 1, "told once")
    }

    @Test func aGuestIsClearedWithoutARequestAndTheSessionsEndClears() async {
        repository.stored = own
        let store = harness.makeMyCoachStore()
        await store.loadIfStale()

        store.sessionDidEnd()
        #expect(!store.isCoach && !store.hasLoaded)
        harness.identity.currentUserID = nil
        await store.loadIfStale()
        await store.reload()
        #expect(repository.loadCount == 1 && !store.isCoach)
    }

    /// A first save makes the caller a coach: the store holds the answer, keeps it for the next launch, tells the
    /// siblings and logs the event with ids only.
    @Test func savingCreatesTheCoachAndTellsTheSiblings() async throws {
        let store = harness.makeMyCoachStore()
        await store.loadIfStale()

        let saved = try #require(await store.save(.fixture()).coach)
        #expect(store.coach == saved && store.isCoach && saved.headline == "Club coach for adults")
        #expect(repository.savedDrafts == [.fixture()] && harness.changes.version == 1)
        let created = harness.logger.messages(in: .coaches, at: .info).mentioning("Coach profile created", "u-1")
        #expect(created.count == 1 && created.mentioning("1 offers", "listed").count == 1)
        #expect(harness.makeMyCoachStore().isCoach, "kept for the next launch")
        await store.loadIfStale()
        #expect(repository.loadCount == 1, "its own save costs no reload")

        var paused = CoachDraft.fixture()
        paused.listed = false
        _ = await store.save(paused)
        #expect(store.coach?.listed == false)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Coach profile saved", "paused") == 1)
    }

    /// A lost race is repeated once; a refusal is reported and leaves the store as it was.
    @Test func aSaveRepeatsALostRaceAndReportsARefusal() async {
        repository.stored = own
        let store = harness.makeMyCoachStore()
        await store.loadIfStale()

        repository.transientErrors = [.tryAgain]
        #expect(await store.save(.fixture()).coach != nil && repository.savedDrafts.count == 2)

        repository.writeError = AppError.contentRejected
        #expect(await store.save(.fixture()) == .notStored)
        #expect(harness.errorCenter.current?.error == .contentRejected && store.coach?.headline == "Club coach for adults")
        #expect(harness.logger.count(in: .coaches, at: .warning, mentioning: "Saving the coach profile", "failed") == 1)
        #expect(harness.logger.count(in: .coaches, at: .error) == 0, "a refused text is no fault")
    }

    /// A save refused because a pack holds an offer leaves the coach as it was and marks everything of coaches
    /// changed, so the packs asked of the coach are read again: the request or the pack that holds the offer
    /// is then on the Coaching pane, where it is answered or closed. No other refusal says anything of packs.
    @Test func aSaveAPackRefusedHasThePacksReadAgain() async {
        repository.stored = own
        let store = harness.makeMyCoachStore()
        await store.loadIfStale()
        let asked = FakePackRepository()
        let packs = MyPacksStore(repository: asked,
                                 identity: harness.identity,
                                 changes: harness.changes,
                                 errorCenter: harness.errorCenter,
                                 logger: harness.logger)
        await packs.loadIfStale(as: .coach)

        repository.writeError = AppError.offerHasPacks
        #expect(await store.save(.fixture()) == .notStored)
        #expect(harness.errorCenter.current?.error == .offerHasPacks && harness.changes.version == 1)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "pack holds an offer", "read again") == 1)
        await packs.loadIfStale(as: .coach)
        #expect(asked.listedRoles == [.coach, .coach] && store.coach?.headline == own.headline)

        repository.writeError = AppError.contentRejected
        #expect(await store.save(.fixture()) == .notStored)
        #expect(harness.changes.version == 1, "nothing of packs in any other refusal")
    }

    /// The backend commits before it answers: a save whose answer was lost is read back, and one that landed
    /// reports nothing.
    @Test func aSaveWhoseAnswerWasLostIsReadBack() async {
        let store = harness.makeMyCoachStore()
        repository.lostAnswerError = AppError.network

        let saved = await store.save(.fixture())
        #expect(saved.coach != nil && store.isCoach && harness.errorCenter.current == nil)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "landed despite") == 1)

        repository.writeError = AppError.network
        var other = CoachDraft.fixture()
        other.headline = "Another headline"
        #expect(await store.save(other) == .notStored, "the read-back shows the old headline: it did not land")
        #expect(harness.errorCenter.current?.error == .network && store.coach?.headline == "Club coach for adults")
    }

    /// A coach without a venue is stored at a coarser spot than the one sent, so the coach read back never
    /// equals the draft's spot: the save is recognised as landed all the same.
    @Test func aLostAnswerOfASaveWithoutAVenueIsRecognisedAsLanded() async {
        let store = harness.makeMyCoachStore()
        var draft = CoachDraft.fixture(coordinate: Coordinate(latitude: 54.3521, longitude: 18.6466))
        draft.venueName = ""
        repository.lostAnswerError = AppError.network

        let saved = await store.save(draft)

        #expect(saved.coach?.coordinate == Coordinate(latitude: 54.35, longitude: 18.65), "coarser than it was sent")
        #expect(saved.coach?.venueName == nil && store.isCoach && harness.errorCenter.current == nil)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "landed despite") == 1)
    }

    /// An area moved into the cell beside the one stored, and the save never arrived: the coach read back is the
    /// old one in the old cell, less than a step away, and that is no save that landed. The popup says so.
    @Test func aLostAnswerOfAnAreaMovedIntoTheCellBesideIsNotTakenForLanded() async {
        let cell = Coordinate(latitude: 54.35, longitude: 18.60)
        var area = CoachDraft.fixture(coordinate: cell)
        area.venueName = ""
        let store = harness.makeMyCoachStore()
        #expect(await store.save(area).coach?.coordinate == cell)

        var moved = area
        moved.area.pickSpot(Coordinate(latitude: 54.3562, longitude: 18.6031))
        repository.writeError = AppError.network
        #expect(await store.save(moved) == .notStored, "the read-back shows the old cell: it did not land")
        #expect(harness.errorCenter.current?.error == .network && store.coach?.coordinate == cell)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "landed despite") == 0)
    }

    /// One date's hours: set, reset, each told to the siblings and logged; a lost answer is read off the schedule.
    @Test func aDatesHoursAreSetAndResetAndALostAnswerIsReadBack() async {
        repository.stored = own
        let store = harness.makeMyCoachStore()
        let hours = [HoursInterval("09:00", "10:00"), HoursInterval("10:00", "12:00")]

        #expect(await store.setHours(hours, on: day))
        #expect(repository.overrides[day] == hours && harness.changes.version == 1)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Hours of 2026-12-09 set", "1 intervals") == 1)

        repository.lostAnswerError = AppError.availabilityUpdateFailed
        #expect(await store.resetHours(on: day), "the schedule shows the date back on the general hours")
        #expect(repository.scheduleRequests.count == 1 && repository.scheduleRequests[0].from == day)
        #expect(repository.scheduleRequests[0].days == 1)
        #expect(harness.errorCenter.current == nil && harness.changes.version == 2)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Hours of 2026-12-09 reset") == 1)
    }

    @Test func anHoursWriteThatDidNotLandIsReported() async {
        repository.stored = own
        let store = harness.makeMyCoachStore()
        repository.writeError = AppError.network

        #expect(await store.setHours([HoursInterval("09:00", "10:00")], on: day) == false)
        #expect(harness.errorCenter.current?.error == .network && harness.changes.version == 0)

        repository.writeError = AppError.availabilityUpdateFailed
        repository.scheduleError = AppError.scheduleUnavailable
        #expect(await store.resetHours(on: day) == false, "the read-back failed: the failure stands")
        #expect(harness.errorCenter.current?.error == .availabilityUpdateFailed)

        harness.identity.currentUserID = nil
        #expect(await store.setHours([], on: day) == false && repository.hoursWrites.count == 2)
    }
}
