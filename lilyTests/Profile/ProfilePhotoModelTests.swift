import CoreGraphics
import Foundation
import Testing
@testable import lily

/// The caller's photo on its page: a framed pick is prepared as a profile photo, uploaded under a ticket and made
/// the caller's; a failure reaches the popup and leaves what was there.
@MainActor
struct ProfilePhotoModelTests {
    private let repository = FakeProfileRepository()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let preparer = FakePhotoPreparer()
    private let uploader = FakePhotoUploader()
    private let loader = FakePhotoLoader()
    private let errorCenter: ErrorCenter
    private let store: ProfileStore
    private let model: ProfilePhotoModel
    private let crop = CGRect(x: 0.1, y: 0.2, width: 0.5, height: 0.5)

    init() {
        errorCenter = ErrorCenter(logger: logger)
        store = ProfileStore(repository: repository, identity: identity, snapshots: InMemoryListSnapshotStore(), logger: logger)
        model = ProfilePhotoModel(store: store,
                                  photos: .fake(preparer: preparer, uploader: uploader, loader: loader),
                                  errorCenter: errorCenter,
                                  logger: logger)
    }

    @Test func aFramedPickBecomesTheCallersPhoto() async {
        model.pick(Data(repeating: 1, count: 40))
        #expect(model.picked != nil && !model.isBusy)

        await model.use(crop: crop)

        #expect(preparer.calls == [FakePhotoPreparer.Call(bytes: 40, crop: crop, spec: .avatar)])
        #expect(repository.ticketRequests == [PreparedPhoto.fixture().request])
        #expect(uploader.uploads == ["upload-1"] && repository.avatarUploadIDs == ["upload-1"])
        #expect(model.photo == .fixture("upload-1") && loader.kept == [.fixture("upload-1")], "kept, so never downloaded")
        #expect(model.phase == .idle && model.picked == nil && errorCenter.current == nil)
    }

    @Test func theUploadsShareIsShownWhileItRuns() async {
        uploader.shares = [0.25]
        uploader.holdsRequests = true
        model.pick(Data([1]))

        let use = Task { await model.use(crop: crop) }
        await settle(until: { uploader.isHolding })

        #expect(model.phase == .uploading(0.25) && model.uploadShare == 0.25 && model.isBusy)
        uploader.releaseRequests()
        await use.value
        #expect(model.uploadShare == nil)
    }

    @Test func aFailedUploadIsReportedAndLeavesNoPhoto() async {
        uploader.errors = [AppError.photo(.uploadFailed)]
        model.pick(Data([1]))

        await model.use(crop: crop)

        #expect(model.photo == nil && repository.avatarUploadIDs.isEmpty && loader.kept.isEmpty)
        #expect(errorCenter.current?.error == .photo(.uploadFailed) && model.phase == .idle)
        #expect(logger.count(in: .auth, at: .error, mentioning: "Profile photo update failed") == 1)
    }

    /// The backend refuses the ticket before a byte moves: nothing goes up or becomes the photo, the popup says
    /// why and the page is free again.
    @Test func aRefusedTicketUploadsNothingAndIsReported() async {
        repository.ticketResult = .failure(AppError.photo(.tooLarge))
        model.pick(Data([1]))

        await model.use(crop: crop)

        #expect(repository.ticketRequests.count == 1 && uploader.uploads.isEmpty && repository.avatarUploadIDs.isEmpty)
        #expect(model.photo == nil && loader.kept.isEmpty)
        #expect(errorCenter.current?.error == .photo(.tooLarge))
        #expect(model.phase == .idle && !model.isBusy && model.picked == nil)
    }

    @Test func aPickThatIsNoPictureIsReported() async {
        preparer.result = .failure(AppError.photo(.notAPicture))
        model.pick(Data([1]))

        await model.use(crop: crop)

        #expect(errorCenter.current?.error == .photo(.notAPicture) && uploader.uploads.isEmpty)
        errorCenter.dismiss()
        model.pick(Data([1]))
        model.reportUnreadablePick()
        #expect(model.picked == nil && errorCenter.current?.error == .photo(.notAPicture))
    }

    @Test func nothingIsUsedWithoutAPick() async {
        await model.use(crop: crop)
        #expect(preparer.calls.isEmpty && repository.ticketRequests.isEmpty)
    }

    @Test func removingAsksTheStoreOnlyWhileThereIsAPhoto() async {
        await model.remove()
        #expect(repository.avatarRemovals == 0)

        repository.profileResult = .success(.fixture(avatar: .fixture()))
        await store.loadIfNeeded()
        await model.remove()

        #expect(repository.avatarRemovals == 1 && model.photo == nil && model.phase == .idle)
    }

    @Test func aFailedRemovalIsReportedAndThePhotoStays() async {
        repository.profileResult = .success(.fixture(avatar: .fixture()))
        await store.loadIfNeeded()
        repository.updateResult = .failure(AppError.photo(.notFound))

        await model.remove()

        #expect(model.photo != nil && errorCenter.current?.error == .photo(.notFound))
    }
}
