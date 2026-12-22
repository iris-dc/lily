import Foundation

/// The caller's profile photo: the two writes of it, settled like every write of the profile.
extension ProfileStore {
    var avatar: RemotePhoto? { profile?.avatar }

    /// Where to PUT a profile photo and its small copy.
    func requestPhotoUpload(_ request: PhotoUploadRequest) async throws -> PhotoUploadTicket {
        try await repository.requestAvatarUpload(request)
    }

    /// The uploaded photo becomes the caller's. Two devices setting a photo at once is a race the backend names;
    /// it is tried once more. A lost answer is recognised as landed by the photo's address, which carries the
    /// upload's id.
    func setPhoto(uploadID: String) async throws -> Profile {
        let userID = identity.currentUserID
        let updated = try await write(Write(verb: "Photo update", done: "Profile photo set"),
                                      landed: { $0.avatar?.url.lastPathComponent.hasPrefix(uploadID) == true },
                                      send: {
                                          try await LostRace.attemptTwice(delay: AppConfig.API.tryAgainDelay,
                                                                          logger: logger,
                                                                          category: .auth,
                                                                          retrying: "Photo update") {
                                              try await repository.setAvatar(uploadID: uploadID)
                                          }
                                      })
        notePhotoChanged(for: userID)
        return updated
    }

    /// The backend takes the photo out of storage before it forgets it, and says to try again when storage did
    /// not answer; it is tried once more.
    func removePhoto() async throws -> Profile {
        let userID = identity.currentUserID
        let updated = try await write(Write(verb: "Photo removal", done: "Profile photo removed"),
                                      landed: { $0.avatar == nil },
                                      send: {
                                          try await LostRace.attemptTwice(delay: AppConfig.API.tryAgainDelay,
                                                                          logger: logger,
                                                                          category: .auth,
                                                                          retrying: "Photo removal") {
                                              try await repository.removeAvatar()
                                          }
                                      })
        notePhotoChanged(for: userID)
        return updated
    }

    /// Nothing of another caller's is stale: an answer for someone who signed out meanwhile tells nobody.
    private func notePhotoChanged(for userID: String?) {
        if identity.currentUserID == userID { onPhotoChanged?() }
    }
}
