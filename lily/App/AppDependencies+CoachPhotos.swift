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

    /// The photos of the become-a-coach flow, added once the coach is stored. What goes up there is the
    /// caller's: the model hears of a session's end for as long as it lives, so one that ends under the open
    /// flow takes the pictures along whatever becomes of the flow's cover.
    func makeCoachFlowPhotosModel() -> CoachPhotosModel {
        let model = makeCoachPhotosModel(defersAdding: true)
        sessionController.addObserver(model)
        return model
    }
}
