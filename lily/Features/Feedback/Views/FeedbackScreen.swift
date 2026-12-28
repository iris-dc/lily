import SwiftUI

/// The contact form, pushed from Settings: what the message is about, the message, the reply email prefilled from
/// the account, and Send in the bar; once the message went out the page thanks the caller and Done goes back. While
/// the message is on its way there is no way out: no back, and no swipe on the profile sheet around it.
struct FeedbackScreen: View {
    @State private var viewModel: FeedbackViewModel
    @Environment(\.dismiss) private var dismiss

    private typealias Copy = AppBranding.Feedback

    init(viewModel: FeedbackViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ContentScreen {
            if viewModel.isSubmitted {
                EmptyStateView(symbolName: DesignTokens.Symbols.feedbackSent,
                               title: Copy.thanks,
                               message: Copy.thanksMessage)
            } else {
                form
            }
        }
        .navigationTitle(Copy.title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(viewModel.isSubmitting)
        .toolbar { toolbar }
        .tint(Color.lilyAccent)
        .interactiveDismissDisabled(viewModel.isSubmitting)
    }

    private var form: some View {
        Form {
            // A segmented picker in a form draws no label of its own; the section header is its caption.
            Section(Copy.kindTitle) {
                Picker(Copy.kindTitle, selection: $viewModel.draft.kind) {
                    ForEach(FeedbackKind.allCases, id: \.self) { kind in
                        Text(kind.displayName).tag(kind)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
            Section {
                TextField(viewModel.draft.kind.messagePlaceholder, text: $viewModel.draft.message, axis: .vertical)
                    .textInputAutocapitalization(.sentences)
                    .lineLimit(DesignTokens.Layout.feedbackMessageLines)
                    .accessibilityIdentifier(AccessibilityIdentifiers.feedbackMessage)
            } header: {
                Text(Copy.messageTitle)
            } footer: {
                hint(for: .message)
            }
            Section {
                TextField(AppBranding.emailFieldPlaceholder, text: $viewModel.draft.replyEmail)
                    .keyboardType(.emailAddress)
                    .textContentType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier(AccessibilityIdentifiers.feedbackEmail)
            } header: {
                Text(Copy.replyEmailTitle)
            } footer: {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                    if let hint = hint(for: .replyEmail) {
                        hint
                    } else {
                        Text(Copy.replyEmailFooter)
                    }
                    Text(Copy.attachedDetails(viewModel.environment.summary))
                }
            }
        }
        .scrollContentBackground(.hidden)
        .readableColumn()
    }

    /// The field's issue, or nothing.
    private func hint(for field: FeedbackField) -> ValidationHint? {
        viewModel.draft.hint(for: field).map { ValidationHint($0) }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        if viewModel.isSubmitted {
            ToolbarItem(placement: .confirmationAction) {
                Button(Copy.done) { dismiss() }
                    .lilyToolbarTextButton()
                    .accessibilityIdentifier(AccessibilityIdentifiers.feedbackDone)
            }
        } else {
            ToolbarItem(placement: .confirmationAction) {
                DraftSubmitButton(title: Copy.send, isEnabled: viewModel.canSubmit || viewModel.isSubmitting) {
                    await viewModel.submit()
                }
                .accessibilityIdentifier(AccessibilityIdentifiers.feedbackSubmit)
            }
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        FeedbackScreen(viewModel: dependencies.makeFeedbackViewModel())
    }
}
#endif
