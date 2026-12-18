import Foundation
import Testing
@testable import lily

/// When the caller's own coach is read and when it is not: once per freshness window, "no coach" included, never
/// for a change to somebody's booking or for the store's own writes, and again after a change made where the store
/// got no answer; and how a create and a save say what became of them.
@MainActor
struct MyCoachStoreFreshnessTests {
    private let harness = CoachHarness()
    private var repository: FakeMyCoachRepository { harness.ownCoach }
    private let own = Coach.fixture(id: TestFixtures.user.id, weeklyHours: [.fixture()])
    private let day = CoachTime.day("2026-12-09")

    /// The coach is read once per freshness window. What moves the coach-changes counter elsewhere (a booking
    /// asked for, answered, cancelled or reviewed) is no change to the caller's own coach and costs no read.
    @Test func aCoachIsLoadedOncePerTTLAndNotForAChangeToBookings() async {
        let clock = DateClock()
        repository.stored = own
        let store = harness.makeMyCoachStore(now: { clock.now })

        await store.loadIfStale()
        await store.loadIfStale()
        #expect(store.isCoach && store.coach == own && repository.loadCount == 1)

        harness.changes.recordChange()
        await store.loadIfStale()
        #expect(repository.loadCount == 1, "a booking that moved elsewhere says nothing about the caller's coach")

        clock.advance(by: AppConfig.Lists.staleAfter)
        await store.loadIfStale()
        #expect(repository.loadCount == 2, "the usual staleness still asks")
    }

    /// "No coach" is held as long as any other answer: asked once, not again for every change to bookings.
    @Test func noCoachIsRememberedForTheFreshnessWindow() async {
        let clock = DateClock()
        let store = harness.makeMyCoachStore(now: { clock.now })

        await store.loadIfStale()
        harness.changes.recordChange()
        await store.loadIfStale()
        await store.loadIfStale()
        #expect(repository.loadCount == 1 && store.hasLoaded && !store.isCoach)

        clock.advance(by: AppConfig.Lists.staleAfter)
        await store.loadIfStale()
        #expect(repository.loadCount == 2)
    }

    /// A rename changes the name the caller's coach is listed under: the store asks again at its next occasion,
    /// and starts no read of its own. For someone who is no coach nothing changed.
    @Test func aChangeMadeElsewhereToTheCallersCoachIsReadAtTheNextOccasion() async {
        repository.stored = own
        let store = harness.makeMyCoachStore()
        await store.loadIfStale()

        store.markStale()
        #expect(harness.changes.version == 0 && repository.loadCount == 1, "nothing is read or told at once")
        await store.loadIfStale()
        await store.loadIfStale()
        #expect(repository.loadCount == 2)

        let nobody = CoachHarness()
        let none = nobody.makeMyCoachStore()
        await none.loadIfStale()
        none.markStale()
        await none.loadIfStale()
        #expect(nobody.ownCoach.loadCount == 1 && nobody.changes.version == 0)
    }

    /// An account that never chose a name is refused by the backend: the save says so, so the screens can lead to
    /// the name, the popup tells the user, and the refusal is a state, logged at warning.
    @Test func aSaveRefusedForWantOfANameSaysSo() async {
        let store = harness.makeMyCoachStore()
        await store.loadIfStale()
        repository.writeError = AppError.displayNameRequired

        #expect(await store.save(.fixture()) == .nameRequired)
        #expect(harness.errorCenter.current?.error == .displayNameRequired && !store.isCoach)
        #expect(harness.logger.count(in: .coaches, at: .warning, mentioning: "Saving the coach profile", "failed") == 1)
        #expect(harness.logger.messages(in: .coaches, at: .error).isEmpty)
        #expect(await store.create(.fixture(), after: { true }) == .nameRequired)
    }

    /// A create asks first whether the caller is a coach, then lets the flow write its name, then saves: for a
    /// coach nothing after the question happens, and a name that could not be written ends it.
    @Test func aCreateRunsItsPreparationOnlyForSomeoneWhoIsNoCoach() async {
        var prepared = 0
        let store = harness.makeMyCoachStore()

        let refused = await store.create(.fixture()) {
            prepared += 1
            return false
        }
        #expect(refused == .notStored && prepared == 1 && repository.loadCount == 1 && repository.savedDrafts.isEmpty)

        let created = await store.create(.fixture()) {
            prepared += 1
            return true
        }
        #expect(created.coach != nil && prepared == 2 && repository.savedDrafts.count == 1)

        let again = await store.create(.fixture()) {
            prepared += 1
            return true
        }
        #expect(again == .existing(created.coach ?? own) && prepared == 2 && repository.savedDrafts.count == 1)
    }

    /// A store with a read out across a save: the read, and the backend that holds its answer back.
    @MainActor
    private struct ReadAcrossASave {
        let store: MyCoachStore
        let read: Task<Void, Never>
        let backend: EarlyReadMyCoachRepository
    }

    /// A store over a backend whose reads answer what it held when they arrived, loaded; a read of it is out,
    /// its answer taken and on its way, and a save with another headline has landed meanwhile.
    private func makeStoreWithAReadOutAcrossASave() async -> ReadAcrossASave {
        repository.stored = own
        let backend = EarlyReadMyCoachRepository(backend: repository)
        let store = MyCoachStore(repository: backend,
                                 identity: harness.identity,
                                 changes: harness.changes,
                                 errorCenter: harness.errorCenter,
                                 logger: harness.logger,
                                 snapshots: harness.snapshots,
                                 tryAgainDelay: .zero)
        await store.loadIfStale()
        var edited = CoachDraft.fixture()
        edited.headline = "Another headline"

        backend.answerHold.isEnabled = true
        let read = Task { await store.reload() }
        await settle(until: { backend.answerHold.isHolding })
        #expect(await store.save(edited).coach?.headline == "Another headline")
        return ReadAcrossASave(store: store, read: read, backend: backend)
    }

    /// A read of the own coach left before a save and answers after it, with the coach as it was. That answer
    /// is never put over the save: not for the moment the read takes to run once more, and not on the device,
    /// so no screen draws the old coach and no editor starts from it.
    @Test func anAnswerAskedBeforeASaveIsNeverPutOverIt() async {
        let out = await makeStoreWithAReadOutAcrossASave()
        let store = out.store

        // The read runs once more; held, so what stands meanwhile can be looked at.
        repository.holdsRequests = true
        out.backend.answerHold.release()
        await settle(until: { repository.isHolding })
        #expect(store.coach?.headline == "Another headline", "the old answer was dropped, not shown meanwhile")
        #expect(harness.makeMyCoachStore().coach?.headline == "Another headline", "nor kept for the next launch")
        #expect(repository.loadCount == 3 && store.isLoading, "the read that was out, and one more")
        #expect(harness.logger.count(in: .cache, at: .debug, mentioning: "asked before a change made here", "dropped") == 1)

        repository.releaseRequests()
        await out.read.value
        #expect(store.coach?.headline == "Another headline")
        await store.loadIfStale()
        #expect(repository.loadCount == 3 && harness.errorCenter.current == nil, "current from then on")
    }

    /// If the read that runs once more fails, the saved coach still stands, in the store and on the device;
    /// the failure is told as any read's.
    @Test func theSavedCoachStandsWhenTheRepeatedReadFails() async {
        let out = await makeStoreWithAReadOutAcrossASave()
        let store = out.store

        repository.loadError = AppError.coachesUnavailable
        out.backend.answerHold.release()
        await out.read.value

        #expect(store.coach?.headline == "Another headline" && store.loadFailed && repository.loadCount == 3)
        #expect(harness.makeMyCoachStore().coach?.headline == "Another headline")
        #expect(harness.errorCenter.current?.error == .coachesUnavailable)
    }

    /// With no read out, a save's answer is the store's coach: the save starts no read and the next occasion
    /// costs none; a change made elsewhere while the save was out is still owed one. What this guards is how
    /// the save's own count is acknowledged: left unacknowledged, the next occasion reads; acknowledged
    /// whatever the store was current for, the change made elsewhere is never read.
    @Test func aSaveCostsNoReadUnlessTheCoachChangedElsewhereMeanwhile() async {
        repository.stored = own
        let store = harness.makeMyCoachStore()
        await store.loadIfStale()

        #expect(await store.save(.fixture()).coach != nil)
        await drain()
        #expect(repository.loadCount == 1 && !store.isLoading, "the save itself starts no read")
        await store.loadIfStale()
        #expect(repository.loadCount == 1, "and the next occasion costs none")

        repository.saveHold.isEnabled = true
        let save = Task { await store.save(.fixture()) }
        await settle(until: { repository.saveHold.isHolding })
        store.markStale()
        repository.saveHold.release()
        #expect(await save.value.coach != nil)
        await store.loadIfStale()
        #expect(repository.loadCount == 2, "the rename the save's answer may predate is read")
    }

    /// A date's hours are no part of the coach the store holds: writing them tells the lists and reads nothing.
    @Test func anHoursWriteCostsNoReadOfTheCoach() async {
        repository.stored = own
        let store = harness.makeMyCoachStore()
        await store.loadIfStale()

        #expect(await store.setHours([HoursInterval("09:00", "10:00")], on: day))
        #expect(await store.resetHours(on: day))
        await store.loadIfStale()

        #expect(repository.loadCount == 1 && harness.changes.version == 2)
    }
}
