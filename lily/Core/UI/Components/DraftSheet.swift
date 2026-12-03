import SwiftUI

/// The shell every create/edit sheet shares: `DraftScreen` at the root of the sheet's own stack, with Cancel, on the
/// form sheet's sizing, and the popup mounted here because a sheet is drawn above the root's. It holds the model
/// the page holds, to prepare the draft once for the whole sheet.
struct DraftSheet<Model: DraftSubmitting, Form: View>: View {
    @State private var viewModel: Model
    private let title: String
    private let submitTitle: String
    private let cancelIdentifier: String
    private let submitIdentifier: String
    private let errorCenter: ErrorCenter
    private let form: (Model) -> Form

    init(
        viewModel: Model,
        title: String,
        submitTitle: String,
        cancelIdentifier: String,
        submitIdentifier: String,
        errorCenter: ErrorCenter,
        @ViewBuilder form: @escaping (Model) -> Form
    ) {
        _viewModel = State(initialValue: viewModel)
        self.title = title
        self.submitTitle = submitTitle
        self.cancelIdentifier = cancelIdentifier
        self.submitIdentifier = submitIdentifier
        self.errorCenter = errorCenter
        self.form = form
    }

    var body: some View {
        NavigationStack {
            DraftScreen(viewModel: viewModel,
                        title: title,
                        submitTitle: submitTitle,
                        cancelIdentifier: cancelIdentifier,
                        submitIdentifier: submitIdentifier,
                        prepares: false,
                        form: form)
        }
        .lilyFormSheet()
        .errorPopup(errorCenter)
        .task { await viewModel.prepare() }
    }
}
