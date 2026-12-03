import SwiftUI

/// The page every create/edit flow shares: the feature's form under the submit button in the bar, leaving once the
/// backend answered. At the root of a sheet (`DraftSheet`) it carries Cancel; pushed on a stack (an editor inside the
/// profile sheet) the bar's back button is the way out. While the write is out there is no way out at all: no
/// Cancel, no back, no swipe on the sheet around it, so its outcome is never unknown.
struct DraftScreen<Model: DraftSubmitting, Form: View>: View {
    @State private var viewModel: Model
    private let title: String
    private let submitTitle: String
    /// Cancel's identifier at a sheet's root; `nil` for a pushed page, which has the back button.
    private let cancelIdentifier: String?
    private let submitIdentifier: String
    /// Whether the page prepares the draft itself: a pushed page does; `DraftSheet` does it for its whole stack, so
    /// a page pushed over the form and popped again (the map) never prepares twice.
    private let prepares: Bool
    private let form: (Model) -> Form
    @Environment(\.dismiss) private var dismiss

    init(
        viewModel: Model,
        title: String,
        submitTitle: String,
        cancelIdentifier: String? = nil,
        submitIdentifier: String,
        prepares: Bool = true,
        @ViewBuilder form: @escaping (Model) -> Form
    ) {
        _viewModel = State(initialValue: viewModel)
        self.title = title
        self.submitTitle = submitTitle
        self.cancelIdentifier = cancelIdentifier
        self.submitIdentifier = submitIdentifier
        self.prepares = prepares
        self.form = form
    }

    var body: some View {
        ContentScreen {
            form(viewModel)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(viewModel.isSubmitting)
        // Semantic placements get the native sheet treatment: a `.borderless` Cancel in an iOS 26 toolbar collapses to
        // an icon-sized circle ("Ca…"), and a prominent capsule whose toolbar glass is hidden renders its disabled
        // state as black text on nothing.
        .toolbar {
            if let cancelIdentifier {
                ToolbarItem(placement: .cancellationAction) {
                    Button(AppBranding.Forms.cancel, role: .cancel) { dismiss() }
                        .lilyToolbarTextButton()
                        .disabled(viewModel.isSubmitting)
                        .accessibilityIdentifier(cancelIdentifier)
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                DraftSubmitButton(title: submitTitle, isEnabled: viewModel.canSubmit || viewModel.isSubmitting) {
                    await viewModel.submit()
                }
                .accessibilityIdentifier(submitIdentifier)
            }
        }
        .tint(Color.lilyAccent)
        .interactiveDismissDisabled(viewModel.isSubmitting)
        .task {
            if prepares { await viewModel.prepare() }
        }
        .onChange(of: viewModel.isDone) {
            if viewModel.isDone { dismiss() }
        }
    }
}
