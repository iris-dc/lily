import Foundation

#if DEBUG
/// The caller's coach's photos in the mock, by the backend's rules: a ticket needs no coach, an upload joins the
/// coach's photos last (a repeat answers the coach as stored, the eleventh is `PHOTO_LIMIT_REACHED`), an order
/// must name exactly the photos held (anything else is the race the backend names), and a removal of a photo that
/// is not there answers the coach as stored.
extension MockCoachRepository {
    func requestPhotoUpload(_ request: PhotoUploadRequest) async throws -> PhotoUploadTicket {
        try requireCaller()
        guard request.sizeBytes <= AppConfig.Media.coachPhotoMaxBytes,
              request.thumbnailSizeBytes <= AppConfig.Media.coachPhotoThumbnailMaxBytes else { throw AppError.photo(.tooLarge) }
        return photos.ticket(now: now())
    }

    func addPhoto(_ payload: AddCoachPhotoPayload) async throws -> Coach {
        var coach = try ownCoach()
        if coach.photos.contains(where: { photos.isUpload(payload.uploadId, servedAs: $0.photo) }) {
            return read(coach, asOwner: true)
        }
        guard coach.photos.count < AppConfig.Media.coachPhotosMax else { throw AppError.photo(.limitReached) }
        let stored = try photos.publish(payload.uploadId)
        coach.photos.append(CoachPhoto(id: payload.uploadId,
                                       url: stored.url,
                                       thumbUrl: stored.thumbUrl,
                                       width: payload.width,
                                       height: payload.height))
        return store(coach, "photo added (\(coach.photos.count))")
    }

    func orderPhotos(_ ids: [String]) async throws -> Coach {
        var coach = try ownCoach()
        guard Set(ids) == Set(coach.photos.map(\.id)), ids.count == coach.photos.count else { throw AppError.tryAgain }
        coach.photos = ids.compactMap { id in coach.photos.first { $0.id == id } }
        return store(coach, "photos ordered")
    }

    func removePhoto(id: String) async throws -> Coach {
        var coach = try ownCoach()
        guard let photo = coach.photos.first(where: { $0.id == id }) else { return read(coach, asOwner: true) }
        photos.remove(photo.photo)
        coach.photos.removeAll { $0.id == id }
        return store(coach, "photo removed (\(coach.photos.count))")
    }

    private func store(_ coach: Coach, _ what: String) -> Coach {
        storedCoaches[MockCoachFixtures.callerMarker] = coach
        logger.info(.coaches, "Mock coach \(what)")
        return read(coach, asOwner: true)
    }
}
#endif
