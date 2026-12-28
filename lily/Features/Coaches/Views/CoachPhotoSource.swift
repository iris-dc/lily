import SwiftUI

/// The library or the camera for a coach's photos, wherever it is pushed: the page is left first (`leave`), then
/// what was picked goes to the model, which the page behind shows going up. A pick the library could not hand
/// over whole is told.
struct CoachPhotoSource: View {
    let step: CoachPhotoStep
    let model: CoachPhotosModel
    /// Takes the page off the stack it stands on.
    let leave: () -> Void

    var body: some View {
        switch step {
        case .library:
            PhotoLibraryPage(limit: max(model.placesLeft, 1),
                             onPick: { pictures, unread in
                                 leave()
                                 if unread > 0 { model.reportFailedPick() }
                                 Task { await model.add(pictures) }
                             },
                             onFailure: {
                                 leave()
                                 model.reportFailedPick()
                             })
        case .camera:
            CameraPage { shot in
                leave()
                Task { await model.add([shot]) }
            }
        }
    }
}
