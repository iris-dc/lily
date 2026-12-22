import Foundation

/// The coach's photos: each write answers the whole coach, which becomes the store's, and the lists and the
/// coach's page behind reload. A lost answer is read off the own coach.
extension MyCoachStore: CoachPhotoWriting {
    func requestPhotoUpload(_ request: PhotoUploadRequest) async throws -> PhotoUploadTicket {
        try await repository.requestPhotoUpload(request)
    }

    func addPhoto(uploadID: String, width: Int, height: Int, quietly: Bool) async -> Result<CoachPhoto, AppError> {
        let payload = AddCoachPhotoPayload(uploadId: uploadID, width: width, height: height)
        let written = await writePhotos("Adding photo \(uploadID)",
                                        quietly: quietly,
                                        landed: { $0.photos.contains { $0.id == uploadID } },
                                        send: { [repository] in try await repository.addPhoto(payload) })
        return written.flatMap { coach in
            coach.photos.first { $0.id == uploadID }.map(Result.success) ?? .failure(.photo(.notFound))
        }
    }

    func orderPhotos(_ ids: [String]) async -> Bool {
        let written = await writePhotos("Ordering \(ids.count) photos",
                                        landed: { $0.photos.map(\.id) == ids },
                                        send: { [repository] in try await repository.orderPhotos(ids) })
        // A set that changed under the order (another device, a photo that landed meanwhile): the next try is
        // made over what the coach holds now.
        if case .failure(.tryAgain) = written {
            markStale()
            await loadIfStale(quietly: true)
        }
        return (try? written.get()) != nil
    }

    func removePhoto(id: String) async -> Bool {
        let written = await writePhotos("Removing photo \(id)",
                                        landed: { !$0.photos.contains { $0.id == id } },
                                        send: { [repository] in try await repository.removePhoto(id: id) })
        return (try? written.get()) != nil
    }

    /// A lost connection or a failure the backend did not name: the write may have landed.
    private static func leavesPhotosUnknown(_ error: AppError) -> Bool {
        error == .network || error == .photo(.uploadFailed) || error == .photo(.updateFailed)
    }

    /// One write of the photos. The answer is the coach as the backend holds it; a failure that leaves the
    /// outcome unknown is settled by reading the own coach back. Like a save, the answer is current for
    /// everything recorded until the write was sent and counts as a change of the store's own, so a read of the
    /// own coach that was out meanwhile runs once more, and the coach's page and the lists reload. A failure
    /// answers what refused it, `.photo(.updateFailed)` where nothing named it.
    private func writePhotos(_ what: String,
                             quietly: Bool = false,
                             landed: @escaping (Coach) -> Bool,
                             send: @escaping () async throws -> Coach) async -> Result<Coach, AppError> {
        guard let userID = identity.currentUserID else { return .failure(.sessionExpired) }
        let asked = ownChanges.version
        var stored: Coach?
        var refusal: AppError?
        let readBack = LostAnswer<Coach?>(category: .coaches,
                                          logger: logger,
                                          leavesOutcomeUnknown: Self.leavesPhotosUnknown,
                                          refetch: { [repository] in try await repository.coach() },
                                          apply: { stored = $0 })
        let expected: (AppError) -> Bool = { PhotoFailure.isExpected($0) || $0 == .photo(.notFound) || $0 == .coachNotFound }
        let gate = quietly
            ? WriteGate(category: .coaches,
                        logger: logger,
                        tryAgainDelay: tryAgainDelay,
                        report: { refusal = $0 as? AppError },
                        isExpected: expected)
            : writeGate({ refusal = $0 }, expecting: expected)
        let done = await gate.run("\(what) of user \(userID)",
                                  settling: { error in
                                      await readBack.settle(what, despite: error) { $0.map(landed) ?? false }.isLanded
                                  },
                                  { stored = try await send() })
        guard done, let stored, identity.isStillCaller(userID, orDrop: "Coach photos answer", logger: logger) else {
            return .failure(refusal ?? .photo(.updateFailed))
        }
        keep(stored, for: userID)
        loader.acknowledge(version: asked)
        let before = ownChanges.version
        ownChanges.recordChange()
        loader.acknowledge(version: ownChanges.version, after: before)
        changes.recordChange()
        logger.info(.coaches, "\(what) landed for user \(userID) (\(stored.photos.count) photos)")
        return .success(stored)
    }
}
