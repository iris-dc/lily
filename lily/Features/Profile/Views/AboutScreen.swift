import SwiftUI

/// The "About you" editor, pushed from Profile: one growing field and Save in the bar, over the shared `DraftScreen`. The footer says where
/// the text shows, or that it is over the cap; an emptied field clears the bio.
struct AboutScreen: View {
    let viewModel: AboutViewModel

    private typealias Copy = AppBranding.About

    var body: some View {
        DraftScreen(viewModel: viewModel,
                    title: Copy.title,
                    submitTitle: Copy.save,
                    submitIdentifier: AccessibilityIdentifiers.profileAboutSave) { model in
            @Bindable var model = model
            Form {
                Section {
                    TextField(Copy.placeholder, text: $model.draft.text, axis: .vertical)
                        .textInputAutocapitalization(.sentences)
                        .lineLimit(DesignTokens.Layout.aboutFieldLines)
                        .accessibilityIdentifier(AccessibilityIdentifiers.profileAboutField)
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

#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        AboutScreen(viewModel: dependencies.makeAboutViewModel())
    }
}
