import Foundation
import Testing
@testable import lily

/// The become-a-coach flow with its photos step: the step is on the walk only where photos are taken, nothing is
/// sent while a picture is still going up, and the pictures join the coach the flow stores.
@MainActor
struct CoachWizardPhotosTests {
    private let flow = CoachWizardHarness()
    private let uploader = FakePhotoUploader()
    private let picture = Data(repeating: 7, count: 20)

    private func makeModel() -> CoachWizardModel {
        let photos = CoachPhotosModel(store: flow.store,
                                      writer: flow.store,
                                      photos: .fake(uploader: uploader),
                                      errorCenter: flow.coach.errorCenter,
                                      logger: flow.coach.logger,
                                      defersAdding: true)
        let model = CoachWizardModel(editor: flow.coach.makeEditor(store: flow.store, location: flow.location),
                                     logger: flow.coach.logger,
                                     photos: photos,
                                     onDone: flow.done.record)
        model.editor.draft = .fixture()
        model.path = Array(model.steps.dropFirst())
        return model
    }

    @Test func thePhotosStepStandsBeforeTheLastLookOnlyWherePhotosAreTaken() {
        let with = CoachWizardStep.walk(photos: true)
        #expect(with.suffix(2) == [.photos, .preview] && !CoachWizardStep.walk(photos: false).contains(.photos))
        #expect(makeModel().steps == with && flow.makeModel().steps == CoachWizardStep.walk(photos: false))
    }

    @Test func nothingIsSentWhileAPictureIsGoingUp() async throws {
        let model = makeModel()
        let photos = try #require(model.photos)
        #expect(model.allowsNext(from: .photos), "nothing is owed on the step")
        uploader.holdsRequests = true
        let adding = Task { await photos.add([picture]) }
        await settle(until: { uploader.isHolding })

        #expect(!model.canSubmit && !model.allowsNext(from: .photos), "the step is left once its pictures are up")
        await model.submit()
        #expect(flow.coach.ownCoach.savedDrafts.isEmpty)

        uploader.releaseRequests()
        await adding.value
        #expect(model.canSubmit)
    }

    @Test func thePicturesJoinTheCoachTheFlowStores() async throws {
        let model = makeModel()
        let photos = try #require(model.photos)
        await photos.add([picture, picture])

        await model.submit()

        #expect(flow.done.values.count == 1 && model.path.last == .done && !model.isSubmitting)
        #expect(flow.coach.ownCoach.addedPhotos.map(\.uploadId) == ["upload-1", "upload-2"])
        #expect(flow.store.coach?.photos.map(\.id) == ["upload-1", "upload-2"])
        #expect(flow.coach.logger.count(in: .coaches, at: .info, mentioning: "Coach wizard added its photos") == 1)
    }

    @Test func aFlowThatIsLeftTakesItsPicturesAlong() async throws {
        let model = makeModel()
        let photos = try #require(model.photos)
        await photos.add([picture, picture])
        #expect(photos.pending.count == 2)

        model.noteClosed()

        #expect(photos.pending.isEmpty && flow.coach.ownCoach.addedPhotos.isEmpty)
    }

    /// The coach stands whatever becomes of the photos.
    @Test func aPictureThatCannotBeAddedDoesNotUndoTheCoach() async throws {
        let model = makeModel()
        let photos = try #require(model.photos)
        await photos.add([picture])
        flow.coach.ownCoach.photoAddError = AppError.photo(.notFound)

        await model.submit()

        #expect(flow.done.values.count == 1 && model.path.last == .done && flow.store.isCoach)
        #expect(flow.coach.errorCenter.current?.error == .photo(.notAllAdded))
        #expect(flow.coach.logger.count(in: .coaches, at: .warning, mentioning: "could not add every photo") == 1)
    }
}
