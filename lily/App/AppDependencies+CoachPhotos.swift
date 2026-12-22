import Foundation

/// A coach's photos in the composition root.
extension AppDependencies {
    /// The own-coach store as the writer of the coach's photos.
    var coachPhotoWriter: any CoachPhotoWriting { coaches.myCoach }

    /// The caller's coach's photos, for the page that manages them: the stored ones off the own-coach store,
    /// each write through it.
    func makeCoachPhotosModel(defersAdding: Bool = false) -> CoachPhotosModel {
        CoachPhotosModel(store: myCoach,
                         writer: coachPhotoWriter,
                         photos: photos,
                         errorCenter: errorCenter,
                         logger: logger,
                         defersAdding: defersAdding)
    }
}
