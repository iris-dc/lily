import Foundation
import Testing
@testable import lily

/// What becomes of a tile whose picture did not make it: another try with what still stands, or no tile at all.
extension CoachPhotosModelTests {
    @Test func aFailedUploadOffersAnotherTryWithTheSameFiles() async throws {
        let model = await makeModel()
        uploader.errors = [AppError.photo(.uploadFailed)]

        await model.add([picture])

        let tile = try #require(model.pending.first)
        #expect(tile.state == .failed && model.stored.isEmpty && !model.isUploading)
        #expect(harness.errorCenter.current?.error == .photo(.uploadFailed))
        #expect(harness.logger.count(in: .coaches, at: .error, mentioning: "Coach photo upload failed") == 1)

        await model.retry(tile.id)

        #expect(model.stored.map(\.id) == ["upload-2"] && model.pending.isEmpty)
        #expect(preparer.calls.count == 1 && repository.photoTicketRequests.count == 2, "prepared once, a fresh ticket")
    }

    /// The backend refuses the ticket before a byte moves: nothing goes up or joins the coach and the popup says
    /// why; the tile's next try asks for a ticket again and lands.
    @Test func aRefusedTicketUploadsNothingAndTheNextTryAsksAgain() async throws {
        let model = await makeModel()
        repository.photoTicket = .failure(AppError.photo(.tooLarge))

        await model.add([picture])

        let tile = try #require(model.pending.first)
        #expect(tile.state == .failed && uploader.uploads.isEmpty && repository.addedPhotos.isEmpty && !model.isUploading)
        #expect(harness.errorCenter.current?.error == .photo(.tooLarge))

        repository.photoTicket = nil
        await model.retry(tile.id)

        #expect(repository.photoTicketRequests.count == 2 && uploader.uploads == ["upload-2"])
        #expect(model.stored.map(\.id) == ["upload-2"] && model.pending.isEmpty && preparer.calls.count == 1)
    }

    /// A refusal spent the upload: another try sends the picture again under a new ticket.
    @Test func aRefusedAddLeavesTheTileToTryAgainWithANewUpload() async throws {
        let model = await makeModel()
        repository.photoAddError = AppError.photo(.notFound)

        await model.add([picture])

        let tile = try #require(model.pending.first)
        #expect(tile.state == .failed && model.stored.isEmpty && loader.kept.isEmpty)
        #expect(harness.errorCenter.current?.error == .photo(.notFound), "told by the store's write")

        repository.photoAddError = nil
        await model.retry(tile.id)

        #expect(uploader.uploads == ["upload-1", "upload-2"] && model.stored.map(\.id) == ["upload-2"])
    }

    /// The answer never came and the read-back could not tell: the upload stands, so another try sends the add
    /// alone and the coach never holds the picture twice.
    @Test func anAddWhoseAnswerNeverCameIsSentAgainWithoutThePicture() async throws {
        let model = await makeModel()
        repository.photoAddError = AppError.network

        await model.add([picture])
        let tile = try #require(model.pending.first)
        #expect(tile.state == .failed)

        repository.photoAddError = nil
        await model.retry(tile.id)

        #expect(uploader.uploads == ["upload-1"], "the picture went up once")
        #expect(repository.addedPhotos.map(\.uploadId) == ["upload-1", "upload-1"] && model.stored.map(\.id) == ["upload-1"])
        #expect(model.pending.isEmpty && preparer.calls.count == 1)
    }

    /// Where the coach can hold no more, another try has nothing to gain: the popup told, the tile goes.
    @Test func whereNoMoreFitTheTileGoes() async {
        let model = await makeModel()
        repository.photoAddError = AppError.photo(.limitReached)

        await model.add([picture])

        #expect(model.pending.isEmpty && model.stored.isEmpty)
        #expect(harness.errorCenter.current?.error == .photo(.limitReached))
    }

    /// The refusal holds for every picture still queued: none of them is prepared or uploaded to earn it again,
    /// and the caller is told once.
    @Test func aRefusalThatHoldsForEveryPictureEndsTheQueue() async {
        let model = await makeModel()
        repository.photoAddError = AppError.photo(.limitReached)

        await model.add([picture, picture, picture])

        #expect(model.pending.isEmpty && model.stored.isEmpty)
        #expect(uploader.uploads == ["upload-1"] && preparer.calls.count == 1, "one picture went up, not three")
        #expect(harness.logger.count(in: .ui, at: .info, mentioning: "Presenting error") == 1, "told once")
        #expect(harness.logger.count(in: .coaches, at: .warning, mentioning: "2 still queued") == 1)
    }

    /// The backend's verdict on the bytes is final, as the device's own is: the tile goes and offers no try that
    /// could only upload the same two files again. The pictures behind it still take their turn.
    @Test func aPhotoTheBackendCallsNoPictureLeavesNoTileToTryAgain() async {
        let model = await makeModel()
        repository.photoAddError = AppError.photo(.notAPicture)

        await model.add([picture, picture])

        #expect(model.pending.isEmpty && model.stored.isEmpty, "no tile left offering another try")
        #expect(uploader.uploads == ["upload-1", "upload-2"], "each picture is judged by itself, once")
        #expect(harness.errorCenter.current?.error == .photo(.notAPicture))
    }

    /// Photos switched off are learnt from the ticket's refusal, before anything goes up: the same end, and no
    /// tile left offering a try that cannot pass.
    @Test func aTicketRefusedBecausePhotosAreOffEndsTheQueueToo() async {
        let model = await makeModel()
        repository.photoTicket = .failure(AppError.photo(.disabled))

        await model.add([picture, picture])

        #expect(model.pending.isEmpty && uploader.uploads.isEmpty && repository.photoTicketRequests.count == 1)
        #expect(harness.errorCenter.current?.error == .photo(.disabled))
    }

    @Test func aTileGivenUpWhileItsUploadFailsTellsNobody() async throws {
        let model = await makeModel()
        uploader.holdsRequests = true
        let adding = Task { await model.add([picture]) }
        await settle(until: { uploader.isHolding })
        model.discard(try #require(model.pending.first).id)
        uploader.errors = [AppError.photo(.uploadFailed)]

        uploader.releaseRequests()
        await adding.value

        #expect(harness.errorCenter.current == nil && model.pending.isEmpty)
        #expect(harness.logger.count(in: .coaches, at: .error, mentioning: "Coach photo upload failed") == 0)
    }

    /// A picture over its cap is a refusal the screen expects: told, and logged at warning, not as a fault.
    @Test func aPictureOverItsCapIsAWarning() async {
        let model = await makeModel()
        preparer.result = .failure(AppError.photo(.tooLarge))

        await model.add([picture])

        #expect(harness.errorCenter.current?.error == .photo(.tooLarge) && model.pending.map(\.state) == [.failed])
        #expect(harness.logger.count(in: .coaches, at: .warning, mentioning: "Coach photo upload failed") == 1)
        #expect(harness.logger.count(in: .coaches, at: .error, mentioning: "Coach photo upload failed") == 0)
    }

    @Test func aPictureTheDeviceCannotReadLeavesNoTile() async {
        let model = await makeModel()
        preparer.result = .failure(AppError.photo(.notAPicture))

        await model.add([picture])

        #expect(model.pending.isEmpty && uploader.uploads.isEmpty)
        #expect(harness.errorCenter.current?.error == .photo(.notAPicture))
    }
}
