import Foundation
import Testing
@testable import lily

/// The caller's profile photo below the screen: the three routes, the store's two writes settled like every write
/// of the profile, and the mock's rules, which mirror Laurel's.
@MainActor
struct ProfilePhotoTests {
    private let client = FakeAPIClient()
    private let repository = FakeProfileRepository()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let snapshots = InMemoryListSnapshotStore()
    private let bucket = MockPhotoStore()

    private var remote: RemoteProfileRepository { RemoteProfileRepository(client: client) }

    private func makeStore() -> ProfileStore {
        ProfileStore(repository: repository, identity: identity, snapshots: snapshots, logger: logger)
    }

    private func makeMock() -> MockProfileRepository {
        MockProfileRepository(identity: identity, logger: logger, photos: bucket)
    }

    @Test func theTicketIsAskedWithTheTwoSizes() async throws {
        client.responses = [PhotoUploadTicket.fixture()]

        let sizes = PhotoUploadRequest(sizeBytes: 73_211, thumbnailSizeBytes: 11_002)
        let ticket = try await remote.requestAvatarUpload(sizes)

        #expect(ticket == .fixture())
        let request = try #require(client.requests.first)
        #expect(request.method == .post && request.path == "/api/profile/avatar/uploads")
        let json = try ContractSamples.jsonObject(of: sizes, as: Int.self)
        #expect(json == ["sizeBytes": 73_211, "thumbnailSizeBytes": 11_002])
    }

    @Test func settingAndRemovingUseTheAvatarRoute() async throws {
        let withPhoto = Profile.fixture(avatar: .fixture("upload-1"))
        client.responses = [withPhoto, Profile.fixture()]

        let set = try await remote.setAvatar(uploadID: "upload-1")
        let removed = try await remote.removeAvatar()
        #expect(set == withPhoto && removed.avatar == nil)

        #expect(client.requests.map(\.method) == [.put, .delete])
        #expect(client.requests.allSatisfy { $0.path == "/api/profile/avatar" })
        #expect(client.requests[0].body as? PhotoUploadRef == PhotoUploadRef(uploadId: "upload-1"))
        #expect(client.requests[1].body == nil)
    }

    @Test func aTicketDecodesAsTheContractShowsIt() throws {
        let json = """
        {"uploadId":"01JF","upload":{"url":"https://b.example/incoming/u1/01JF","headers":{"Content-Type":"image/jpeg"}},\
        "thumbnailUpload":{"url":"https://b.example/incoming/u1/01JF/thumb","headers":{"Content-Length":"11002"}},\
        "expiresAt":"2026-12-22T10:15:00Z"}
        """
        let ticket = try ContractSamples.decode(PhotoUploadTicket.self, from: json)
        #expect(ticket.uploadId == "01JF" && ticket.upload.headers == ["Content-Type": "image/jpeg"])
        #expect(ticket.thumbnailUpload.url.path() == "/incoming/u1/01JF/thumb")
    }

    @Test func aSetPhotoBecomesTheStoresAndTheNextLaunchsFirstFrame() async throws {
        let store = makeStore()
        await store.loadIfNeeded()
        #expect(store.avatar == nil)

        let updated = try await store.setPhoto(uploadID: "upload-1")

        #expect(repository.avatarUploadIDs == ["upload-1"] && store.avatar == .fixture("upload-1"))
        #expect(snapshots.load(Profile.self, for: ListSnapshotKey(list: "profile", userID: TestFixtures.user.id)) == updated)
        #expect(logger.count(in: .auth, at: .info, mentioning: "Profile photo set", TestFixtures.user.id) == 1)
        #expect(!logger.entries.contains { $0.message.contains("https://") }, "ids only, never an address")
    }

    /// A lost answer is settled by reading the profile back: the photo's address carries the upload's id.
    @Test(arguments: [("upload-1", true), ("another", false)])
    func aLostAnswerIsReadBackAndRecognisedByTheUploadsID(stored: String, lands: Bool) async {
        let store = makeStore()
        await store.loadIfNeeded()
        repository.updateResult = .failure(AppError.photo(.uploadFailed))
        repository.profileResult = .success(.fixture(avatar: .fixture(stored)))

        let updated = try? await store.setPhoto(uploadID: "upload-1")

        #expect((updated != nil) == lands && (store.avatar != nil) == lands)
        #expect(logger.count(in: .auth, at: .info, mentioning: "Photo update landed despite") == (lands ? 1 : 0))
    }

    /// What shows the caller's circle elsewhere (their coach) hears of a photo set and of one removed, as of a rename.
    @Test func aPhotoSetOrRemovedIsToldOnce() async throws {
        let store = makeStore()
        await store.loadIfNeeded()
        var told = 0
        store.onPhotoChanged = { told += 1 }

        _ = try await store.setPhoto(uploadID: "upload-1")
        #expect(told == 1)
        _ = try await store.removePhoto()
        #expect(told == 2)

        repository.updateResult = .failure(AppError.photo(.notFound))
        _ = try? await store.setPhoto(uploadID: "upload-2")
        #expect(told == 2, "a refused write tells nobody")
    }

    /// The backend deletes the photo from storage before it forgets it and says to try again when storage did
    /// not answer: the removal is repeated once, and a second refusal is the caller's to see.
    @Test func aRemovalToldToTryAgainIsRepeatedOnce() async throws {
        let store = makeStore()
        await store.loadIfNeeded()
        repository.removalRefusals = [.tryAgain]

        let bare = try await store.removePhoto()
        #expect(bare.avatar == nil && repository.avatarRemovals == 2)

        repository.removalRefusals = [.tryAgain, .tryAgain]
        await #expect(throws: AppError.tryAgain) { try await store.removePhoto() }
        #expect(repository.avatarRemovals == 4, "twice, not more")
    }

    @Test func aRefusalIsNotReadBack() async {
        let store = makeStore()
        await store.loadIfNeeded()
        repository.updateResult = .failure(AppError.photo(.notFound))

        await #expect(throws: AppError.photo(.notFound)) { try await store.setPhoto(uploadID: "upload-1") }

        #expect(repository.profileCallCount == 1 && store.avatar == nil)
    }

    @Test func aRemovalLeavesNoPhoto() async throws {
        repository.profileResult = .success(.fixture(avatar: .fixture()))
        let store = makeStore()
        await store.loadIfNeeded()
        #expect(store.avatar != nil)

        _ = try await store.removePhoto()

        #expect(repository.avatarRemovals == 1 && store.avatar == nil)
        #expect(logger.count(in: .auth, at: .info, mentioning: "Profile photo removed") == 1)
    }

    @Test func aRenameKeepsThePhoto() async throws {
        let mock = makeMock()
        let ticket = try await mock.requestAvatarUpload(PhotoUploadRequest(sizeBytes: 10, thumbnailSizeBytes: 5))
        bucket.receive(ticket.uploadId, photo: Data([1]), thumbnail: Data([2]))
        let set = try await mock.setAvatar(uploadID: ticket.uploadId)

        let renamed = try await mock.updateDisplayName("Alex Kim")

        #expect(renamed.avatar == set.avatar && renamed.avatar != nil)
    }

    /// The mock's rules are Laurel's: a size over the cap is refused at the ticket, an upload that never arrived is
    /// not found, a repeat answers the profile as stored, a new photo takes the old one's place and its bytes go.
    @Test func theMockKeepsTheBackendsRules() async throws {
        let mock = makeMock()
        let tooLarge = PhotoUploadRequest(sizeBytes: AppConfig.Media.avatarMaxBytes + 1, thumbnailSizeBytes: 5)
        await #expect(throws: AppError.photo(.tooLarge)) { try await mock.requestAvatarUpload(tooLarge) }
        await #expect(throws: AppError.photo(.notFound)) { try await mock.setAvatar(uploadID: "never-uploaded") }

        let first = try await mock.requestAvatarUpload(PhotoUploadRequest(sizeBytes: 10, thumbnailSizeBytes: 5))
        bucket.receive(first.uploadId, photo: Data([1]), thumbnail: Data([2]))
        let set = try await mock.setAvatar(uploadID: first.uploadId)
        let photo = try #require(set.avatar)
        #expect(bucket.bytes(at: photo.url) == Data([1]) && bucket.bytes(at: photo.thumbUrl) == Data([2]))
        let repeated = try await mock.setAvatar(uploadID: first.uploadId)
        #expect(repeated == set, "a repeat answers the profile as stored")
        let me = TestFixtures.user.id
        #expect(bucket.avatar(of: me, caller: me) == photo, "and the mock world's people see it")

        let second = try await mock.requestAvatarUpload(PhotoUploadRequest(sizeBytes: 10, thumbnailSizeBytes: 5))
        bucket.receive(second.uploadId, photo: Data([3]), thumbnail: Data([4]))
        let replaced = try await mock.setAvatar(uploadID: second.uploadId)
        #expect(replaced.avatar != photo && bucket.bytes(at: photo.url) == nil, "the replaced photo's bytes go")

        let removed = try await mock.removeAvatar()
        let removedAgain = try await mock.removeAvatar()
        #expect(removed.avatar == nil && removedAgain.avatar == nil, "removing twice is fine")
        #expect(bucket.avatar(of: TestFixtures.user.id, caller: TestFixtures.user.id) == nil)
    }

    @Test func aGuestIsRefused() async {
        identity.currentUserID = nil
        let mock = makeMock()
        await #expect(throws: AppError.sessionExpired) {
            try await mock.requestAvatarUpload(PhotoUploadRequest(sizeBytes: 1, thumbnailSizeBytes: 1))
        }
    }
}
