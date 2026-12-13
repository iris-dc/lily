import SwiftUI

/// The first step that asks something: what the caller coaches, as the interests picker's bubbles, up to three. A
/// tap past the third does nothing; the caption says the limit. Every step of this flow ends above the bar's
/// button and fades out into it (`fadesIntoBar`), instead of running on under it: the honeycomb as on the
/// interests page, and a page with a field so that the button, lifted by the keyboard, never stands over the row
/// under the field.
struct CoachSportsPage: View {
    let wizard: CoachWizardModel
    let onCancel: () -> Void

    private static var step: CoachWizardStep { .sports }

    var body: some View {
        WizardStepScaffold(wizard: wizard, step: Self.step, fadesIntoBar: true, onCancel: onCancel) {
            InterestsPicker(offered: AppConfig.Interests.offered,
                            isSelected: { wizard.editor.draft.types.contains($0) },
                            toggle: { wizard.editor.draft.toggle($0) })
            WizardIssueHint(message: wizard.blockingMessage(on: Self.step))
        }
    }
}

/// The name the coach is listed under, the headline of their card and what they write about themselves. The
/// cursor starts in the name field while there is no name, else in the headline.
struct CoachAboutPage: View {
    let wizard: CoachWizardModel
    let onCancel: () -> Void
    @FocusState private var focusedField: CoachAboutFields.Field?

    private static var step: CoachWizardStep { .about }

    var body: some View {
        @Bindable var editor = wizard.editor
        WizardStepScaffold(wizard: wizard,
                           step: Self.step,
                           scrollTarget: focusedField.map { AnyHashable($0) },
                           fadesIntoBar: true,
                           onCancel: onCancel) {
            CoachAboutFields(draft: $editor.draft, focus: $focusedField)
            // The name's own line stands under its field; here, what the headline or the text still needs.
            WizardIssueHint(message: editor.draft.nameIssues.isEmpty ? wizard.blockingMessage(on: Self.step) : nil)
        }
        // Focus drops the moment the stack moves, so a pop-return never re-presents the keyboard over the bar.
        .onChange(of: wizard.path) { focusedField = nil }
        .onAppear { focusedField = wizard.editor.draft.trimmedDisplayName.isEmpty ? .name : .headline }
    }
}

/// The offers the coach builds, each added or edited on a pushed page.
struct CoachOffersPage: View {
    let wizard: CoachWizardModel
    let onCancel: () -> Void

    private static var step: CoachWizardStep { .offers }

    var body: some View {
        WizardStepScaffold(wizard: wizard, step: Self.step, fadesIntoBar: true, onCancel: onCancel) {
            CoachOffersList(offers: wizard.editor.draft.offers, canAdd: wizard.editor.draft.canAddOffer) {
                CoachWizardStep.offer(id: $0)
            }
            WizardIssueHint(message: wizard.blockingMessage(on: Self.step))
        }
    }
}

/// Where the coach works, picked as an event's place is, and under it where exactly they meet people there,
/// which a coach may leave out.
struct CoachPlacePage: View {
    let wizard: CoachWizardModel
    let onCancel: () -> Void
    @FocusState private var isMeetingPointFocused: Bool

    private static var step: CoachWizardStep { .place }

    var body: some View {
        @Bindable var editor = wizard.editor
        WizardStepScaffold(wizard: wizard,
                           step: Self.step,
                           scrollTarget: isMeetingPointFocused ? AnyHashable(CoachMeetingPointField.scrollID) : nil,
                           fadesIntoBar: true,
                           onCancel: onCancel) {
            CoachPlaceFields(editor: editor) {
                WizardPlaceMapRow(mapStep: CoachWizardStep.map,
                                  identifier: AccessibilityIdentifiers.coachPlaceMap,
                                  placeChosen: editor.draft.placeChosen,
                                  hasSpot: editor.draft.coordinate != nil)
            }
            // The meeting point's own line stands under its field; here, what the place itself still needs.
            WizardIssueHint(message: editor.draft.placeIssues.first.map(AppBranding.Coaches.Become.message(for:)))
            CoachMeetingPointField(draft: $editor.draft, focus: $isMeetingPointFocused)
        }
        // Focus drops the moment the stack moves, so a pop-return never re-presents the keyboard over the bar.
        .onChange(of: wizard.path) { isMeetingPointFocused = false }
    }
}

/// General availability as weekly rules, the first one offered, each added or edited on a pushed page. The last
/// step that asks something: Next leads to the look at what players will see.
struct CoachHoursPage: View {
    let wizard: CoachWizardModel
    let onCancel: () -> Void

    private static var step: CoachWizardStep { .hours }

    var body: some View {
        WizardStepScaffold(wizard: wizard, step: Self.step, fadesIntoBar: true, onCancel: onCancel) {
            CoachRulesList(rules: wizard.editor.draft.weeklyHours, canAdd: wizard.editor.draft.canAddRule) {
                CoachWizardStep.rule(index: $0)
            }
            WizardIssueHint(message: wizard.blockingMessage(on: Self.step))
        }
    }
}
