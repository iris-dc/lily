import CoreGraphics
import Foundation
import Testing
@testable import lily

/// A coach's photos while they are managed: pictures go up one at a time and join the coach, a failure leaves a
/// tile to try again, the order and the removals are the store's writes, and in the become-a-coach flow the
/// uploads wait for the coach to exist.
@MainActor
struct CoachPhotosModelTests {
    let harness = CoachHarness()
    let preparer = FakePhotoPreparer()
    let uploader = FakePhotoUploader()
    let loader = FakePhotoLoader()
    var repository: FakeMyCoachRepository { harness.ownCoach }
    let picture = Data(repeating: 7, count: 20)

    func makeModel(photos: [String] = [], isCoach: Bool = true, defersAdding: Bool = false) async -> CoachPhotosModel {
        if isCoach {
            var coach = Coach.fixture(id: TestFixtures.user.id, weeklyHours: [.fixture()])
            coach.photos = photos.map { CoachPhoto.fixture($0) }
            repository.stored = coach
        }
        let store = harness.makeMyCoachStore()
        await store.loadIfStale()
        return CoachPhotosModel(store: store,
                                writer: store,
                                photos: .fake(preparer: preparer, uploader: uploader, loader: loader),
                                errorCenter: harness.errorCenter,
                                logger: harness.logger,
                                defersAdding: defersAdding)
    }

    @Test func aPickedPictureIsPreparedUploadedAndAdded() async {
        let model = await makeModel()

        await model.add([picture])

        #expect(preparer.calls == [FakePhotoPreparer.Call(bytes: 20, crop: nil, spec: .coachPhoto)])
        #expect(repository.photoTicketRequests == [PreparedPhoto.fixture().request] && uploader.uploads == ["upload-1"])
        #expect(repository.addedPhotos == [AddCoachPhotoPayload(uploadId: "upload-1", width: 1024, height: 1024)])
        #expect(model.stored.map(\.id) == ["upload-1"] && model.pending.isEmpty && model.count == 1)
        #expect(loader.kept == [.fixture("upload-1", folder: "coaches/c1")], "kept, so the page never downloads it")
        #expect(harness.errorCenter.current == nil)
    }

    /// The tile that adds opens the library's or the camera's page; in a run without system pickers the
    /// stand-in picture is taken at once in the library's place, and the camera's page still opens.
    @Test func aTapOnTheAddingTileOpensItsPageOrTakesTheStandIn() async {
        let model = await makeModel()
        var opened: [CoachPhotoStep] = []
        model.pick(from: .library) { opened.append($0) }
        model.pick(from: .camera) { opened.append($0) }
        #expect(opened == [.library, .camera] && model.pending.isEmpty)

        var photos = PhotoDependencies.fake(preparer: preparer, uploader: uploader, loader: loader)
        photos.standInPick = { [picture] in picture }
        let standingIn = CoachPhotosModel(store: model.store,
                                          writer: model.writer,
                                          photos: photos,
                                          errorCenter: harness.errorCenter,
                                          logger: harness.logger)
        standingIn.pick(from: .library) { opened.append($0) }
        standingIn.pick(from: .camera) { opened.append($0) }
        await settle(until: { standingIn.stored.count == 1 })

        #expect(opened == [.library, .camera, .camera], "the library's page is not opened for a stand-in")
        #expect(uploader.uploads == ["upload-1"] && standingIn.pending.isEmpty)
    }

    @Test func picturesGoUpOneAtATimeInTheOrderPicked() async {
        let model = await makeModel(photos: ["a"])

        await model.add([picture, picture, picture])

        #expect(uploader.uploads == ["upload-1", "upload-2", "upload-3"])
        #expect(model.stored.map(\.id) == ["a", "upload-1", "upload-2", "upload-3"] && model.placesLeft == 6)
    }

    @Test func onlyAsManyAsThereArePlacesAreTaken() async {
        let model = await makeModel(photos: (1...9).map { "p\($0)" })

        await model.add([picture, picture, picture])
        await model.add([picture])

        #expect(preparer.calls.count == 1 && model.count == model.limit && model.placesLeft == 0)
    }

    /// A picture that lands changes the set an order must name: the order waits for it.
    @Test func theOrderIsHeldWhileAPictureIsLanding() async {
        let model = await makeModel(photos: ["a", "b"])
        uploader.holdsRequests = true
        let adding = Task { await model.add([picture]) }
        await settle(until: { uploader.isHolding })

        #expect(model.holdsOrder)
        await model.makeCover("b")
        #expect(repository.photoOrders.isEmpty && model.stored.map(\.id) == ["a", "b"])

        uploader.releaseRequests()
        await adding.value
        #expect(!model.holdsOrder)
    }

    @Test func aPhotoMovesOnePlaceWithoutBeingCarried() async {
        let model = await makeModel(photos: ["a", "b", "c"])

        await model.step("a", by: 1)
        #expect(model.stored.map(\.id) == ["b", "a", "c"])
        await model.step("c", by: -1)
        #expect(model.stored.map(\.id) == ["b", "c", "a"])
        await model.step("b", by: -1)
        await model.step("a", by: 1)
        #expect(repository.photoOrders.count == 2, "the first has nothing before it, the last nothing after")
    }

    /// What is on its way belongs to the caller who picked it.
    @Test func whatIsOnItsWayGoesWithTheSession() async {
        let model = await makeModel()
        uploader.errors = [AppError.photo(.uploadFailed)]
        await model.add([picture])
        #expect(model.pending.count == 1)

        model.sessionDidEnd()

        #expect(model.pending.isEmpty && model.stored.isEmpty)
    }

    @Test func aTileGivenUpWhileItsPictureGoesUpAddsNothing() async throws {
        let model = await makeModel()
        uploader.holdsRequests = true
        let adding = Task { await model.add([picture]) }
        await settle(until: { uploader.isHolding })
        let tile = try #require(model.pending.first)
        #expect(tile.state == .uploading(0.5) && model.isUploading && model.count == 1)

        model.discard(tile.id)
        uploader.releaseRequests()
        await adding.value

        #expect(repository.addedPhotos.isEmpty && model.pending.isEmpty && model.stored.isEmpty)
    }

    @Test func aPickThatGaveNoPictureIsTold() async {
        let model = await makeModel()

        model.reportFailedPick()

        #expect(harness.errorCenter.current?.error == .photo(.notAPicture))
        #expect(harness.logger.count(in: .coaches, at: .warning, mentioning: "gave no picture") == 1)
    }

    @Test func theCoverAndTheOrderAreWrittenAsWholeOrders() async {
        let model = await makeModel(photos: ["a", "b", "c"])

        await model.makeCover("c")
        #expect(repository.photoOrders == [["c", "a", "b"]] && model.stored.map(\.id) == ["c", "a", "b"])

        await model.move("a", before: "c")
        #expect(repository.photoOrders.last == ["a", "c", "b"] && model.stored.map(\.id) == ["a", "c", "b"])

        await model.makeCover("a")
        await model.move("b", before: "b")
        await model.move("b", before: "stranger")
        #expect(repository.photoOrders.count == 2 && !model.isWriting, "the cover is the cover; nothing moves onto itself")
    }

    /// A carried tile lands on the photo under the finger; itself, a gap and a tile that is gone are no place.
    @Test func aCarriedTileTakesThePlaceUnderTheFinger() {
        let frames = ["a": CGRect(x: 0, y: 0, width: 100, height: 100),
                      "b": CGRect(x: 108, y: 0, width: 100, height: 100),
                      "gone": CGRect(x: 108, y: 0, width: 100, height: 100)]
        let lift = PhotoLift(id: "a", translation: CGSize(width: 110, height: 4))

        #expect(lift.target(at: CGPoint(x: 150, y: 50), among: ["a", "b"], frames: frames) == "b")
        #expect(lift.target(at: CGPoint(x: 50, y: 50), among: ["a", "b"], frames: frames) == nil, "its own place")
        #expect(lift.target(at: CGPoint(x: 104, y: 50), among: ["a", "b"], frames: frames) == nil, "the gap between tiles")
        #expect(lift.target(at: CGPoint(x: 150, y: 50), among: ["a"], frames: frames) == nil, "a tile that is gone")
    }

    @Test func aRefusedOrderPutsTheTilesBack() async {
        let model = await makeModel(photos: ["a", "b"])
        repository.writeError = AppError.coachUpdateFailed

        await model.makeCover("b")

        #expect(model.stored.map(\.id) == ["a", "b"] && harness.errorCenter.current != nil)
    }

    @Test func aRemovedPhotoLeavesTheCoach() async {
        let model = await makeModel(photos: ["a", "b"])

        await model.remove("a")

        #expect(repository.removedPhotoIDs == ["a"] && model.stored.map(\.id) == ["b"] && model.count == 1)
    }

    /// The become-a-coach flow: nobody is a coach yet, so uploads wait as ready tiles.
    @Test func inTheFlowUploadsWaitForTheCoach() async throws {
        let model = await makeModel(isCoach: false, defersAdding: true)

        await model.add([picture, picture])

        #expect(model.pending.map(\.state) == [.ready, .ready] && repository.addedPhotos.isEmpty)
        #expect(model.stored.isEmpty && model.count == 2 && !model.isUploading)

        model.makePendingCover(try #require(model.pending.last?.id))
        repository.stored = Coach.fixture(id: TestFixtures.user.id)
        let allLanded = await model.addReady()

        #expect(allLanded && repository.addedPhotos.map(\.uploadId) == ["upload-2", "upload-1"], "the cover goes first")
        #expect(model.pending.isEmpty && loader.kept.count == 2 && harness.errorCenter.current == nil)
    }

    @Test func inTheFlowAPictureThatDidNotMakeItIsToldOnceWithTheLot() async {
        let model = await makeModel(isCoach: false, defersAdding: true)
        uploader.errors = [AppError.photo(.uploadFailed)]
        await model.add([picture, picture])
        #expect(model.pending.map(\.state) == [.failed, .ready])
        harness.errorCenter.dismiss()
        repository.stored = Coach.fixture(id: TestFixtures.user.id)

        let allLanded = await model.addReady()

        #expect(!allLanded && repository.addedPhotos.map(\.uploadId) == ["upload-2"] && model.pending.isEmpty)
        #expect(harness.errorCenter.current?.error == .photo(.notAllAdded))
    }
}
