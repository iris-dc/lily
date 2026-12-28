import SwiftUI

/// The become-a-coach flow over the shared wizard shell: eight steps in the creation wizard's chrome (how coaching
/// works, what the caller coaches, about them, their offers, where, when, their photos, and the last look at what
/// players will see, whose button sends the draft; the photos step is left out where photos are not taken), the
/// pages a step pushes over itself (an offer's editor, a rule's editor, the map, the library, the camera), and the
/// end that stands once the coach is stored. The shell owns the stack, the discard question, the locks while the
/// save is out, the popup and the one aurora; this maps each path entry to its page and reports the draft's edits.
struct CoachWizardView: View {
    @State private var model: CoachWizardModel
    private let errorCenter: ErrorCenter

    init(model: CoachWizardModel, errorCenter: ErrorCenter) {
        _model = State(initialValue: model)
        self.errorCenter = errorCenter
    }

    var body: some View {
        @Bindable var model = model
        WizardShell(path: $model.path,
                    first: model.steps.first,
                    isSubmitting: model.isSubmitting,
                    isDirty: model.isDirty,
                    isDone: model.isLeaving,
                    errorCenter: errorCenter) { step, onCancel in
            page(for: step, onCancel: onCancel)
        }
        .task { await model.prepare() }
        .onChange(of: model.editor.draft) { model.noteDraftChanged() }
    }

    @ViewBuilder
    private func page(for step: CoachWizardStep, onCancel: @escaping () -> Void) -> some View {
        switch step {
        case .intro, .sports, .about, .offers, .place, .hours, .photos, .preview: stepPage(step, onCancel: onCancel)
        case .offer, .rule, .map: pushedPage(step)
        case .photoLibrary, .photoCamera: CoachWizardPhotoSource(wizard: model, step: step)
        case .done: CoachWizardEndPage(wizard: model)
        }
    }

    /// A step of the walk, in the shared chrome.
    @ViewBuilder
    private func stepPage(_ step: CoachWizardStep, onCancel: @escaping () -> Void) -> some View {
        switch step {
        case .intro: CoachIntroPage(wizard: model, onCancel: onCancel)
        case .sports: CoachSportsPage(wizard: model, onCancel: onCancel)
        case .about: CoachAboutPage(wizard: model, onCancel: onCancel)
        case .offers: CoachOffersPage(wizard: model, onCancel: onCancel)
        case .place: CoachPlacePage(wizard: model, onCancel: onCancel)
        case .hours: CoachHoursPage(wizard: model, onCancel: onCancel)
        case .photos: CoachPhotosStepPage(wizard: model, onCancel: onCancel)
        case .preview: CoachPreviewPage(wizard: model, onCancel: onCancel)
        case .offer, .rule, .map, .photoLibrary, .photoCamera, .done: EmptyView()
        }
    }

    /// A page a step pushes over itself. Over the draft of someone who is no coach yet nothing is sent: the edit
    /// joins the draft and the page leaves. What is typed there is the model's to keep: a width change makes the
    /// page again.
    @ViewBuilder
    private func pushedPage(_ step: CoachWizardStep) -> some View {
        @Bindable var editor = model.editor
        switch step {
        case .offer(let id):
            CoachOfferEditorPage(editor: editor, offerID: id, standsInWizard: true, typed: model.typedOffer(on: step)) {
                model.keep($0, on: step)
            }
        case .rule(let index):
            CoachRuleEditorPage(editor: editor, index: index, standsInWizard: true, typed: model.typedRule(on: step)) {
                model.keep($0, on: step)
            }
        case .map: WizardMapPage(draft: $editor.draft.area, placeChosen: editor.draft.area.isChosen)
        case .intro, .sports, .about, .offers, .place, .hours, .photos, .preview, .photoLibrary, .photoCamera, .done:
            EmptyView()
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    CoachWizardView(model: dependencies.makeCoachWizardModel(), errorCenter: dependencies.errorCenter)
}
#endif
