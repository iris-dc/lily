import Foundation
import Testing
@testable import lily

/// Session packs as the composition root wires them: the boundary chosen as the bookings' is, the store and the
/// writers on one world and one change counter, and the session's end.
@MainActor
struct AppDependenciesPackTests {
    private let activeID = MockCoachFixtures.callerActivePackID

    /// The starts of Marta's private lesson that are free now, an hour or more apart, so several can be asked
    /// for one after another.
    private func freeLessonStarts(_ dependencies: AppDependencies) async throws -> [Date] {
        let marta = try await dependencies.coachRepository.coach(id: MockCoachFixtures.martaID)
        let slots = try await dependencies.coachRepository.slots(coachID: marta.id,
                                                                 offerID: MockCoachFixtures.martaPrivateLessonID,
                                                                 from: CalendarDay(.now, in: marta.zone),
                                                                 days: 14)
        var apart: [Date] = []
        for start in slots.slots.filter({ $0.free }).map(\.startsAt) where start >= (apart.last ?? .distantPast) + 2 * .hour {
            apart.append(start)
        }
        return apart
    }

    /// A request for a private lesson with Marta from the caller's pack with her.
    private func packSession(at start: Date, _ dependencies: AppDependencies) async throws -> BookingRequest {
        let marta = try await dependencies.coachRepository.coach(id: MockCoachFixtures.martaID)
        let lesson = try #require(marta.offer(id: MockCoachFixtures.martaPrivateLessonID))
        return BookingRequest(coachID: marta.id, offer: lesson, startsAt: start, packID: activeID)
    }

    @Test func mockEventsPutOneWorldBehindThePacksAndTheDefaultTheBackend() {
        let mocked = AppDependencies.makeDefault(arguments: [AppConfig.LaunchArguments.mockEvents], defaults: makeTestDefaults())
        let world = mocked.bookingRepository as? MockCoachRepository
        #expect(world != nil && mocked.packs.repository as? MockCoachRepository === world, "the bookings' own world")
        #expect(mocked.coaches.myPacks === mocked.packs.myPacks, "one store behind the booking writer and the pack writer")
        #expect(makePreviewDependencies().packs.repository is MockCoachRepository)

        let remote = AppDependencies.makeDefault(arguments: [], defaults: makeTestDefaults())
        #expect(remote.packs.repository is RemotePackRepository)
    }

    /// The store reads the world's packs, and a session asked from one through the booking writer is one fewer
    /// left in the store with the write, before any read; the pack read again says the same, and the session
    /// cancelled is back at once.
    @Test func aSessionBookedFromAPackIsOneFewerLeftInTheStore() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myPacks.loadIfStale(as: .booker)
        let pack = try #require(dependencies.myPacks.pack(id: activeID))
        #expect(dependencies.myPacks.packs(as: .booker).count == 2 && pack.used == 3 && pack.remaining == 2)
        #expect(dependencies.myPacks.bookablePack(coachID: pack.coachId, offerID: pack.offer.id) == pack)
        let start = try #require(try await freeLessonStarts(dependencies).first)
        let version = dependencies.coachChanges.version

        let request = try await packSession(at: start, dependencies)
        let booking = try #require(await dependencies.bookingWriter.request(request))
        #expect(booking.packId == activeID && booking.packSessions == 5 && dependencies.coachChanges.version == version + 1)
        #expect(dependencies.myPacks.pack(id: activeID)?.remaining == 1, "the count moves with the write")
        #expect(dependencies.myPacks.bookablePack(coachID: pack.coachId, offerID: pack.offer.id)?.used == 4)
        await dependencies.myPacks.reload(as: .booker)
        #expect(dependencies.myPacks.pack(id: activeID)?.remaining == 1 && dependencies.errorCenter.current == nil)

        _ = try #require(await dependencies.bookingWriter.cancel(booking))
        #expect(dependencies.myPacks.pack(id: activeID)?.remaining == 2, "a cancelled session is back with the write")
        await dependencies.myPacks.reload(as: .booker)
        #expect(dependencies.myPacks.pack(id: activeID)?.remaining == 2 && dependencies.errorCenter.current == nil)
    }

    /// A pack asked for through the writer stands in the caller's packs at once, and its withdrawal too.
    @Test func aPackAskedForThroughTheWriterStandsInTheStoreAtOnce() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myPacks.loadIfStale(as: .booker)
        let marta = try await dependencies.coachRepository.coach(id: MockCoachFixtures.martaID)
        let lesson = try #require(marta.offer(id: MockCoachFixtures.martaPrivateLessonID))
        let ten = try #require(lesson.listedPacks.last)
        let version = dependencies.coachChanges.version

        let asked = try #require(await dependencies.packWriter.request(PackRequest(coachID: marta.id, offer: lesson, pack: ten)))
        #expect(asked.status == .pending && asked.sessions == 10 && dependencies.myPacks.packs(as: .booker).first == asked)
        #expect(dependencies.coachChanges.version == version + 1 && dependencies.myPacks.packs(as: .booker).count == 3)

        let withdrawn = try #require(await dependencies.packWriter.cancel(asked))
        #expect(withdrawn.status == .cancelled && dependencies.myPacks.pack(id: asked.id) == withdrawn)
        #expect(dependencies.errorCenter.current == nil)
    }

    /// The coach's side under `-mock-coach`: a request answered through the writer shows answered on that side.
    @Test func theCoachAnswersARequestOnTheirSideOfTheStore() async throws {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        await dependencies.myPacks.loadIfStale(as: .coach)
        let request = try #require(dependencies.myPacks.pack(id: MockCoachFixtures.piotrPackRequestID))
        #expect(dependencies.myPacks.packs(as: .coach).count == 2 && request.canAnswer(as: .coach))

        let approved = try #require(await dependencies.packWriter.approve(request))
        #expect(approved.status == .active && dependencies.myPacks.pack(id: request.id) == approved)
        #expect(dependencies.myPacks.packs(as: .booker).isEmpty, "the other side was not asked for")
    }

    /// Two requests for the last session of a pack through the writer: one is booked, the other is sent again
    /// once and then told that none is left.
    @Test func twoSessionsRacingForTheLastOneEndInOneBooking() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let starts = try await freeLessonStarts(dependencies)
        try #require(starts.count >= 3)
        let earlier = try await packSession(at: starts[0], dependencies)
        _ = try #require(await dependencies.bookingWriter.request(earlier))
        let first = try await packSession(at: starts[1], dependencies)
        let second = try await packSession(at: starts[2], dependencies)

        let racers = [first, second].map { request in Task { await dependencies.bookingWriter.request(request) } }
        var landed: [Booking] = []
        for racer in racers {
            if let booking = await racer.value { landed.append(booking) }
        }

        #expect(landed.count == 1 && dependencies.errorCenter.current?.error == .packExhausted)
        await dependencies.myPacks.reload(as: .booker)
        #expect(dependencies.myPacks.pack(id: activeID)?.remaining == 0)
        let lesson = MockCoachFixtures.martaPrivateLessonID
        #expect(dependencies.myPacks.bookablePack(coachID: MockCoachFixtures.martaID, offerID: lesson) == nil)
    }

    /// The session's end clears both sides; a guest loads nothing.
    @Test func signingOutClearsThePacks() async {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        await dependencies.myPacks.loadIfStale(as: .booker)
        await dependencies.myPacks.loadIfStale(as: .coach)
        #expect(dependencies.myPacks.packs(as: .booker).count == 2 && dependencies.myPacks.packs(as: .coach).count == 2)

        await dependencies.sessionController.signOut()
        #expect(dependencies.myPacks.packs(as: .booker).isEmpty && dependencies.myPacks.packs(as: .coach).isEmpty)
        #expect(!dependencies.myPacks.hasLoaded(as: .booker) && !dependencies.myPacks.hasLoaded(as: .coach))

        await dependencies.myPacks.loadIfStale(as: .booker)
        #expect(dependencies.myPacks.packs(as: .booker).isEmpty)
    }
}
