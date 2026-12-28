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
                CoachPhotoGrid(model: photos, showsFreePlaces: false) { step in
                    photos.pick(from: step) { wizard.path.append($0 == .camera ? .photoCamera : .photoLibrary) }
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
            CoachPhotoSource(step: step == .photoCamera ? .camera : .library, model: photos) {
                wizard.pop(to: .photos)
            }
        }
    }
}
