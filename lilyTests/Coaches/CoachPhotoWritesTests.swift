import Foundation
import Testing
@testable import lily

/// A coach's photos below the screen: the four routes, the own-coach store's writes (each answer the whole coach,
/// a lost one read back), and the mock's rules, which mirror Laurel's.
@MainActor
struct CoachPhotoWritesTests {
    private let client = FakeAPIClient()
    private let harness = CoachHarness()
    private var repository: FakeMyCoachRepository { harness.ownCoach }
    private var remote: RemoteMyCoachRepository { RemoteMyCoachRepository(client: client) }
    private let own = Coach.fixture(id: TestFixtures.user.id, weeklyHours: [.fixture()])

    private func makeLoadedStore(photos: [String] = []) async -> MyCoachStore {
        var coach = own
        coach.photos = photos.map { CoachPhoto.fixture($0) }
        repository.stored = coach
        let store = harness.makeMyCoachStore()
        await store.loadIfStale()
        return store
    }

    @Test func theRoutesAreTheContracts() async throws {
        client.responses = [PhotoUploadTicket.fixture(), own, own, own]

        _ = try await remote.requestPhotoUpload(PhotoUploadRequest(sizeBytes: 338_044, thumbnailSizeBytes: 31_020))
        _ = try await remote.addPhoto(AddCoachPhotoPayload(uploadId: "01JF", width: 2048, height: 1365))
        _ = try await remote.orderPhotos(["b", "a"])
        _ = try await remote.removePhoto(id: "a")

        #expect(client.requests.map(\.method) == [.post, .post, .put, .delete])
        #expect(client.requests.map(\.path) == ["/api/me/coach/photos/uploads", "/api/me/coach/photos",
                                                "/api/me/coach/photos", "/api/me/coach/photos/a"])
        let added = try ContractSamples.jsonObject(of: AddCoachPhotoPayload(uploadId: "01JF", width: 2048, height: 1365))
        #expect(added["uploadId"] as? String == "01JF" && added["width"] as? Int == 2048 && added["height"] as? Int == 1365)
        let order = try ContractSamples.jsonObject(of: CoachPhotoOrderPayload(photoIds: ["b", "a"]), as: [String].self)
        #expect(order == ["photoIds": ["b", "a"]])
    }

    @Test func anAddedPhotoIsTheStoresAndTheListsReload() async {
        let store = await makeLoadedStore(photos: ["a"])

        let added = try? await store.addPhoto(uploadID: "b", width: 1200, height: 900, quietly: false).get()

        #expect(added?.id == "b" && added?.width == 1200 && store.coach?.photos.map(\.id) == ["a", "b"])
        #expect(repository.addedPhotos == [AddCoachPhotoPayload(uploadId: "b", width: 1200, height: 900)])
        #expect(harness.changes.version == 1, "a coach's page and Find show the photos")
        #expect(harness.makeMyCoachStore().coach?.photos.count == 2, "kept for the next launch")
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "Adding photo b", "landed", "2 photos") == 1)
    }

    @Test func anOrderAndARemovalAnswerWhetherTheyLanded() async {
        let store = await makeLoadedStore(photos: ["a", "b", "c"])

        let ordered = await store.orderPhotos(["c", "a", "b"])
        #expect(ordered && store.coach?.photos.map(\.id) == ["c", "a", "b"] && repository.photoOrders == [["c", "a", "b"]])
        let removed = await store.removePhoto(id: "a")
        #expect(removed && store.coach?.photos.map(\.id) == ["c", "b"] && repository.removedPhotoIDs == ["a"])
    }

    /// The backend commits before it answers: a lost answer is read off the own coach.
    @Test func aLostAnswerIsReadBack() async {
        let store = await makeLoadedStore(photos: ["a"])
        repository.lostAnswerError = AppError.network

        let added = try? await store.addPhoto(uploadID: "b", width: 10, height: 10, quietly: false).get()

        #expect(added?.id == "b" && store.coach?.photos.count == 2 && harness.errorCenter.current == nil)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "landed despite") == 1)
    }

    @Test func aRaceIsTriedOnceMoreAndARefusalReported() async {
        let store = await makeLoadedStore(photos: ["a", "b"])
        repository.transientErrors = [.tryAgain]
        let ordered = await store.orderPhotos(["b", "a"])
        #expect(ordered && repository.photoOrders.count == 2)

        repository.writeError = AppError.photo(.limitReached)
        let refused = await store.addPhoto(uploadID: "c", width: 10, height: 10, quietly: false)

        #expect(refused == .failure(.photo(.limitReached)) && store.coach?.photos.count == 2, "the answer says why")
        #expect(harness.errorCenter.current?.error == .photo(.limitReached))
        #expect(harness.logger.count(in: .coaches, at: .warning, mentioning: "Adding photo c", "failed") == 1)
    }

    /// An order is refused when the set changed under it (another device, a photo that landed meanwhile): the
    /// coach is read again, so the next try is made over what they hold now.
    @Test func anOrderOverAChangedSetReadsTheCoachAgain() async {
        let store = await makeLoadedStore(photos: ["a", "b"])
        let loads = repository.loadCount
        repository.transientErrors = [.tryAgain, .tryAgain]

        let ordered = await store.orderPhotos(["b", "a"])

        #expect(!ordered && repository.loadCount == loads + 1 && harness.errorCenter.current?.error == .tryAgain)
    }

    /// The become-a-coach flow adds several at once and tells of them together: one failure is not reported here.
    @Test func aQuietAddReportsNothing() async {
        let store = await makeLoadedStore()
        repository.writeError = AppError.photo(.notFound)

        let added = await store.addPhoto(uploadID: "b", width: 10, height: 10, quietly: true)

        #expect(added == .failure(.photo(.notFound)) && harness.errorCenter.current == nil)
    }

    @Test func nothingIsWrittenForAGuest() async {
        let store = await makeLoadedStore()
        harness.identity.currentUserID = nil
        let added = await store.addPhoto(uploadID: "b", width: 1, height: 1, quietly: false)
        let removed = await store.removePhoto(id: "a")
        #expect(added == .failure(.sessionExpired) && !removed)
        #expect(repository.addedPhotos.isEmpty && repository.removedPhotoIDs.isEmpty)
    }
}

/// The coaches mock keeps the backend's rules for photos.
@MainActor
struct MockCoachPhotoRulesTests {
    private let world = MockCoachWorld(callerIsCoach: true)
    private var mock: MockCoachRepository { world.mock }

    /// Uploads a picture to the mock bucket and adds it, as the app does.
    private func add() async throws -> Coach {
        let ticket = try await mock.requestPhotoUpload(PhotoUploadRequest(sizeBytes: 100, thumbnailSizeBytes: 10))
        mock.photos.receive(ticket.uploadId, photo: Data([1]), thumbnail: Data([2]))
        return try await mock.addPhoto(AddCoachPhotoPayload(uploadId: ticket.uploadId, width: 800, height: 600))
    }

    @Test func aPhotoJoinsLastAndARepeatAnswersTheCoachAsStored() async throws {
        let first = try await add()
        let second = try await add()
        #expect(first.photos.count == 1 && second.photos.count == 2 && second.photos.first == first.photos.first)
        #expect(second.photos[1].width == 800 && second.photos[1].height == 600)

        let repeated = try await mock.addPhoto(AddCoachPhotoPayload(uploadId: second.photos[1].id, width: 800, height: 600))

        let own = try await mock.coach()
        let holdsFirst = try mock.holdsPhoto(second.photos[0].id, ofCoach: second.id)
        let holdsStranger = try mock.holdsPhoto("nope", ofCoach: second.id)
        #expect(repeated.photos == second.photos && own?.photos == second.photos, "the own coach reads them back")
        #expect(holdsFirst && !holdsStranger)

        // A report of a photo the coach no longer holds is told as a photo that is gone, as the backend tells it.
        let moderation = MockModerationRepository(logger: SpyLogger(), reviews: mock)
        _ = try await moderation.report(ReportPayload(target: .coachPhoto(second.photos[0], of: second.id), reason: .spam))
        await #expect(throws: AppError.photo(.gone)) {
            try await moderation.report(ReportPayload(target: .coachPhoto(.fixture("nope"), of: second.id), reason: .spam))
        }
    }

    @Test func theEleventhIsRefusedAndAnUploadThatNeverArrivedNotFound() async throws {
        for _ in 0..<AppConfig.Media.coachPhotosMax { _ = try await add() }

        await #expect(throws: AppError.photo(.limitReached)) { _ = try await add() }
        let tooLarge = PhotoUploadRequest(sizeBytes: AppConfig.Media.coachPhotoMaxBytes + 1, thumbnailSizeBytes: 1)
        await #expect(throws: AppError.photo(.tooLarge)) { try await mock.requestPhotoUpload(tooLarge) }
        let first = try #require(try await mock.coach()?.photos.first)
        _ = try await mock.removePhoto(id: first.id)
        await #expect(throws: AppError.photo(.notFound)) {
            try await mock.addPhoto(AddCoachPhotoPayload(uploadId: "never-uploaded", width: 1, height: 1))
        }
    }

    @Test func anOrderMustNameExactlyThePhotosHeld() async throws {
        _ = try await add()
        let two = try await add()
        let ids = two.photos.map(\.id)

        let ordered = try await mock.orderPhotos(Array(ids.reversed()))

        #expect(ordered.photos.map(\.id) == Array(ids.reversed()))
        await #expect(throws: AppError.tryAgain) { try await mock.orderPhotos([ids[0]]) }
        await #expect(throws: AppError.tryAgain) { try await mock.orderPhotos([ids[0], "stranger"]) }
        let untouched = try await mock.removePhoto(id: "stranger")
        let left = try await mock.removePhoto(id: ids[0])
        #expect(untouched.photos.count == 2, "a photo that is not there changes nothing")
        #expect(left.photos.map(\.id) == [ids[1]])
    }

    /// The whole-profile save never touches the photos.
    @Test func aSaveOfTheProfileKeepsThePhotos() async throws {
        let withPhoto = try await add()

        let saved = try await mock.save(CoachDraft(coach: withPhoto))

        #expect(saved.photos == withPhoto.photos)
    }

    @Test func theWorldsCoachesWearDrawnPhotosAndTheCircleIsTheAccounts() async throws {
        let marta = try await mock.coach(id: MockCoachFixtures.martaID)
        let daniel = try await mock.coach(id: MockCoachFixtures.danielID)
        #expect(marta.photos.count == 3 && daniel.photos.isEmpty)
        #expect(marta.avatar == MockPhotoStore.fixturePortrait(of: MockCoachFixtures.martaID))
        let cover = try #require(marta.photos.first)
        #expect(mock.photos.bytes(at: cover.url) != nil, "a drawn photo is served when asked for")

        mock.photos.setAvatar(.fixture(), of: TestFixtures.user.id)
        let withPhoto = try await mock.coach()
        mock.photos.setAvatar(nil, of: TestFixtures.user.id)
        let without = try await mock.coach()
        #expect(withPhoto?.avatar == .fixture(), "the circle on a coach is the account's photo")
        #expect(without != nil && without?.avatar == nil, "an account that set no photo has none on its coach")
    }
}
