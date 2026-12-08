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
