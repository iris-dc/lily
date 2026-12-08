import SwiftUI

/// The become-a-coach flow over the shared wizard shell: five steps in the creation wizard's chrome (what the
/// caller coaches, about them, their offers, where, when), and the pages a step pushes over itself (an offer's
/// editor, a rule's editor, the map). The shell owns the stack, the discard question, the locks while the save is
/// out, the popup and the one aurora; this maps each path entry to its page and reports the draft's edits.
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
                    isDone: model.isDone,
                    errorCenter: errorCenter) { step, onCancel in
            page(for: step, onCancel: onCancel)
        }
        .task { await model.prepare() }
        .onChange(of: model.editor.draft) { model.noteDraftChanged() }
    }

    @ViewBuilder
    private func page(for step: CoachWizardStep, onCancel: @escaping () -> Void) -> some View {
        @Bindable var editor = model.editor
        switch step {
        case .sports: CoachSportsPage(wizard: model, onCancel: onCancel)
        case .about: CoachAboutPage(wizard: model, onCancel: onCancel)
        case .offers: CoachOffersPage(wizard: model, onCancel: onCancel)
        case .place: CoachPlacePage(wizard: model, onCancel: onCancel)
        case .hours: CoachHoursPage(wizard: model, onCancel: onCancel)
        // Over the draft of someone who is no coach yet nothing is sent: the edit joins the draft and the page leaves.
        // What is typed there is the model's to keep: a width change makes the page again.
        case .offer(let id):
            CoachOfferEditorPage(editor: editor, offerID: id, standsInWizard: true, typed: model.typedOffer(on: step)) {
                model.keep($0, on: step)
            }
        case .rule(let index):
            CoachRuleEditorPage(editor: editor, index: index, standsInWizard: true, typed: model.typedRule(on: step)) {
                model.keep($0, on: step)
            }
        case .map: WizardMapPage(draft: $editor.draft)
        }
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    CoachWizardView(model: dependencies.makeCoachWizardModel(), errorCenter: dependencies.errorCenter)
}
