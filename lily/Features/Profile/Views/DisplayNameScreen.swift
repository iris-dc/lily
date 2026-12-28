import SwiftUI

/// The display name editor, pushed from Profile: one field and Save in the bar, over the shared `DraftScreen` (the
/// way back once the backend answered). The footer says where the name shows, or that it is over the cap.
struct DisplayNameScreen: View {
    let viewModel: DisplayNameViewModel

    private typealias Copy = AppBranding.DisplayName

    var body: some View {
        DraftScreen(viewModel: viewModel,
                    title: Copy.title,
                    submitTitle: Copy.save,
                    submitIdentifier: AccessibilityIdentifiers.profileNameSave) { model in
            @Bindable var model = model
            Form {
                Section {
                    TextField(Copy.placeholder, text: $model.draft.text)
                        .textInputAutocapitalization(.words)
                        .textContentType(.name)
                        .autocorrectionDisabled()
                        .accessibilityIdentifier(AccessibilityIdentifiers.profileNameField)
                } footer: {
                    if let hint = model.draft.hint {
                        ValidationHint(hint)
                    } else {
                        Text(Copy.footer)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .readableColumn()
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        DisplayNameScreen(viewModel: dependencies.makeDisplayNameViewModel())
    }
}
#endif
