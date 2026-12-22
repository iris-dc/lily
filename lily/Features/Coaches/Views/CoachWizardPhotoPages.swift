import SwiftUI

/// The step where a coach-to-be adds photos: the same tiles as on the page that manages them later, without the
/// free places. Nothing is owed here, so Next leads on with none; a picture goes up as it is picked and joins
/// the coach once the flow has stored it.
struct CoachPhotosStepPage: View {
    let wizard: CoachWizardModel
    let onCancel: () -> Void

    var body: some View {
        WizardStepScaffold(wizard: wizard, step: CoachWizardStep.photos, fadesIntoBar: true, onCancel: onCancel) {
            if let photos = wizard.photos {
                CoachPhotoGrid(model: photos, showsFreePlaces: false) { source in
                    switch source {
                    case .camera:
                        wizard.path.append(.photoCamera)
                    case .library:
                        if let standIn = photos.standInPick {
                            Task { await photos.add([standIn]) }
                        } else {
                            wizard.path.append(.photoLibrary)
                        }
                    }
                }
            }
        }
    }
}

/// The library or the camera over the photos step: what is picked goes to the flow's photos and the step comes
/// back, where the upload is seen.
struct CoachWizardPhotoSource: View {
    let wizard: CoachWizardModel
    let step: CoachWizardStep

    var body: some View {
        if let photos = wizard.photos {
            switch step {
            case .photoCamera:
                CameraPage { shot in
                    wizard.pop(to: .photos)
                    Task { await photos.add([shot]) }
                }
            default:
                PhotoLibraryPage(limit: max(photos.placesLeft, 1),
                                 onPick: { pictures, unread in
                                     wizard.pop(to: .photos)
                                     if unread > 0 { photos.reportFailedPick() }
                                     Task { await photos.add(pictures) }
                                 },
                                 onFailure: {
                                     wizard.pop(to: .photos)
                                     photos.reportFailedPick()
                                 })
            }
        }
    }
}
