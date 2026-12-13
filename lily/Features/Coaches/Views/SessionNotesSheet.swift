import SwiftUI

/// The sheet a coach writes a finished session's notes on, or edits them: what was worked on, and under it the
/// homework, which may be left empty. Each field stands under its name, since an edit opens them filled in and
/// a placeholder would never show, and says so when it holds more than the backend takes. Cancel and Save
/// stand in the bar, as on the profile's editors; Save is off until there is something valid and new to save.
/// Under the fields of notes that exist stands the way to remove them, which asks first in the centred alert.
/// While a write is out neither Cancel nor a swipe closes the sheet. A refusal shows in the popup mounted here
/// and leaves the sheet as it was; the sheet closes once the notes are saved or removed.
struct SessionNotesSheet: View {
    /// Held here as the page under it holds it, so the lock reads the model the page submits.
    @State private var viewModel: SessionNotesViewModel
    private let errorCenter: ErrorCenter

    private typealias Copy = AppBranding.Coaches.Notes

    init(viewModel: SessionNotesViewModel, errorCenter: ErrorCenter) {
        _viewModel = State(initialValue: viewModel)
        self.errorCenter = errorCenter
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        return NavigationStack {
            DraftScreen(viewModel: viewModel,
                        title: Copy.title,
                        submitTitle: Copy.save,
                        cancelIdentifier: AccessibilityIdentifiers.sessionNotesCancel,
                        submitIdentifier: AccessibilityIdentifiers.sessionNotesSave) { model in
                SessionNotesForm(model: model)
            }
        }
        .lilyFormSheet(errorCenter: errorCenter, lockedWhile: viewModel.isSubmitting)
        .alert(item: $viewModel.removalAsked,
               title: { _ in Copy.removeTitle },
               actions: { _ in
                   Button(Copy.remove, role: .destructive) {
                       Task { await viewModel.remove() }
                   }
                   Button(AppBranding.Forms.cancel, role: .cancel) {}
               },
               message: { _ in Text(Copy.removeMessage) })
    }
}

/// The sheet's two fields, one under the other, and under them the removal of notes that exist.
private struct SessionNotesForm: View {
    @Bindable var model: SessionNotesViewModel

    private typealias Copy = AppBranding.Coaches.Notes

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                SessionNotesField(title: Copy.summaryField,
                                  text: $model.draft.summary,
                                  lines: DesignTokens.Layout.notesSummaryLines,
                                  identifier: AccessibilityIdentifiers.sessionNotesSummaryField,
                                  crossedLimit: crossed(.summaryTooLong, AppConfig.Coaches.notesSummaryLimit))
                SessionNotesField(title: Copy.homeworkField,
                                  text: $model.draft.homework,
                                  lines: DesignTokens.Layout.notesHomeworkLines,
                                  identifier: AccessibilityIdentifiers.sessionNotesHomeworkField,
                                  crossedLimit: crossed(.homeworkTooLong, AppConfig.Coaches.notesHomeworkLimit))
                if model.isEdit {
                    removeButton
                }
            }
            .padding(DesignTokens.Layout.screenMargin)
            .readableColumn()
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
    }

    /// Red, as the destructive end of a page is, so it never reads as another way to save. It stays as it is
    /// while a write is out; the view model drops the tap.
    private var removeButton: some View {
        Button(role: .destructive) {
            model.askToRemove()
        } label: {
            Text(Copy.remove)
                .frame(maxWidth: .infinity)
        }
        .lilyTextButton(color: .red)
        .accessibilityIdentifier(AccessibilityIdentifiers.sessionNotesRemove)
    }

    /// `limit` while the draft breaks the rule it belongs to; `nil` while the field is within it.
    private func crossed(_ issue: SessionNotesDraft.Issue, _ limit: Int) -> Int? {
        model.issues.contains(issue) ? limit : nil
    }
}

/// One growing field of the notes under its name, with the hint that it holds too much only while it does.
private struct SessionNotesField: View {
    let title: String
    @Binding var text: String
    let lines: ClosedRange<Int>
    let identifier: String
    /// The limit the text is over; `nil` while it is within it.
    let crossedLimit: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.horizontal, DesignTokens.Spacing.xs)
                .accessibilityHidden(true)
            TextField("", text: $text, axis: .vertical)
                .textInputAutocapitalization(.sentences)
                .lineLimit(lines)
                .lilyMultilineField()
                .accessibilityLabel(title)
                .accessibilityIdentifier(identifier)
            if let crossedLimit {
                ValidationHint(AppBranding.Forms.tooLong(limit: crossedLimit))
                    .font(.footnote)
                    .padding(.horizontal, DesignTokens.Spacing.xs)
            }
        }
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: true)
    Color.clear.sheet(isPresented: .constant(true)) {
        if let own = coaches[MockCoachFixtures.callerMarker], let offer = own.offers.first {
            let session = Booking(id: MockCoachFixtures.piotrFinishedSessionID,
                                  coach: own,
                                  bookerId: MockCoachFixtures.personID("Piotr"),
                                  bookerName: "Piotr",
                                  offer: offer,
                                  startsAt: Date.now - .day,
                                  createdAt: .now - 3 * .day)
                .approving(at: .now - 2 * .day)
            let draft = SessionNotesDraft(summary: MockCoachFixtures.notesSummary, homework: MockCoachFixtures.notesHomework)
            let noted = session.writingNotes(draft, at: .now - .hour)
            SessionNotesSheet(viewModel: dependencies.makeSessionNotesViewModel(for: noted) { _ in },
                              errorCenter: dependencies.errorCenter)
        }
    }
}
