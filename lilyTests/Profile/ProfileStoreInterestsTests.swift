import Foundation
import Testing
@testable import lily

/// The store's interests: read with the profile, written through to the backend with the profile replaced and the
/// snapshot kept, a lost answer settled by reading the profile back; and whether the profile held is the backend's
/// answer or the device's snapshot, which is what the interests page is decided on.
@MainActor
struct ProfileStoreInterestsTests {
    private let repository = FakeProfileRepository()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let snapshots = InMemoryListSnapshotStore()
    private let snapshotKey = ListSnapshotKey(list: AppConfig.Lists.profileSnapshot, userID: TestFixtures.user.id)

    private func makeStore() -> ProfileStore {
        ProfileStore(repository: repository, identity: identity, snapshots: snapshots, logger: logger)
    }

    @Test func anInterestsUpdateWritesThroughAndReplacesTheProfile() async throws {
        let store = makeStore()
        await store.loadIfNeeded()
        #expect(store.interests == nil, "an account never asked has no answer")

        let updated = try await store.updateInterests(to: [.football, .padel])

        #expect(repository.updatedInterests == [[.football, .padel]])
        #expect(updated.interests == [.football, .padel] && store.interests == [.football, .padel])
        #expect(snapshots.load(Profile.self, for: snapshotKey) == updated)
        #expect(logger.count(in: .auth, at: .info, mentioning: "Interests updated", TestFixtures.user.id) == 1)
    }

    /// A lost answer is settled like a rename's: the profile read back shows the same set, in whatever order the
    /// backend keeps it, or the empty answer for a skip; a profile still without an answer shows the write did not land.
    @Test(arguments: [LostWrite(sent: [.padel, .football], stored: [.football, .padel], lands: true),
                      LostWrite(sent: [], stored: [], lands: true),
                      LostWrite(sent: [], stored: nil, lands: false),
                      LostWrite(sent: [.padel], stored: [.football], lands: false)])
    func anInterestsWriteWithAnUnknownOutcomeIsSettledByReadingTheProfileBack(_ answer: LostWrite) async {
        let (sent, stored, lands) = (answer.sent, answer.stored, answer.lands)
        let store = makeStore()
        await store.loadIfNeeded()
        repository.updateResult = .failure(AppError.interestsUpdateFailed)
        repository.profileResult = .success(.fixture(interests: stored))

        let outcome: Result<Profile, any Error>
        do {
            outcome = .success(try await store.updateInterests(to: sent))
        } catch {
            outcome = .failure(error)
        }

        #expect(repository.profileCallCount == 2)
        #expect(logger.count(in: .auth, at: .info, mentioning: "Interests update landed despite") == (lands ? 1 : 0))
        if lands {
            #expect((try? outcome.get())?.interests == stored && store.interests == stored)
        } else {
            #expect(throws: AppError.interestsUpdateFailed) { try outcome.get() }
            #expect(store.interests == nil, "the store keeps what it held")
            #expect(logger.count(in: .auth, at: .debug, mentioning: "Interests update did not land") == 1)
        }
    }

    /// One write on the wire at a time, in the order asked: a skip still out cannot land after the pick that followed it.
    @Test func interestsWritesGoOutOneAtATimeInOrder() async throws {
        let store = makeStore()
        await store.loadIfNeeded()
        repository.holdsRequests = true
        let skip = Task { try await store.updateInterests(to: []) }
        await settle(until: { repository.isHolding })
        let pick = Task { try await store.updateInterests(to: [.padel]) }
        await drain()
        #expect(repository.updatedInterests.count == 1, "the pick waits for the skip's answer")

        repository.releaseRequests()
        _ = try await skip.value
        _ = try await pick.value

        #expect(repository.updatedInterests == [[], [.padel]] && store.interests == [.padel])
    }

    /// What was sent, what the profile read back holds, and whether that shows the write landed.
    struct LostWrite: Sendable {
        let sent: [EventType]
        let stored: [EventType]?
        let lands: Bool
    }

    /// The snapshot is a first-frame hint: only the backend's answer for the signed-in user counts as loaded.
    @Test func theProfileIsLoadedOnlyOnceTheBackendAnsweredForTheCaller() async {
        snapshots.save(Profile.fixture(interests: [.padel]),
                       for: snapshotKey)
        let store = makeStore()
        #expect(store.interests == [.padel] && !store.isLoaded, "the snapshot shows, and is not the backend's answer")

        await store.loadIfNeeded()
        #expect(store.isLoaded && store.interests == nil, "the backend's answer replaces the snapshot")

        identity.currentUserID = "someone-else"
        #expect(!store.isLoaded)
    }
}
