import SwiftUI

/// Renaming a group chat from its info screen: the one field, focused as the sheet comes up, Save once the name is
/// valid and differs. Half height, like the app's other one-field sheets.
struct RenameGroupChatSheet: View {
    let viewModel: RenameGroupChatViewModel
    let errorCenter: ErrorCenter

    private typealias Copy = AppBranding.GroupChats

    var body: some View {
        DraftSheet(viewModel: viewModel,
                   title: Copy.renameTitle,
                   submitTitle: Copy.save,
                   cancelIdentifier: AccessibilityIdentifiers.renameChatCancel,
                   submitIdentifier: AccessibilityIdentifiers.renameChatSave,
                   errorCenter: errorCenter) { model in
            RenameGroupChatForm(viewModel: model)
        }
        .presentationDetents([.medium])
    }
}

private struct RenameGroupChatForm: View {
    @Bindable var viewModel: RenameGroupChatViewModel
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            TextField(AppBranding.GroupChats.namePrompt, text: $viewModel.name)
                .textInputAutocapitalization(.sentences)
                .submitLabel(.done)
                .focused($isFocused)
                .accessibilityIdentifier(AccessibilityIdentifiers.renameChatName)
                .lilyField()
            if let issue = viewModel.issues.first {
                ValidationHint(AppBranding.GroupChats.hint(for: issue))
                    .font(LilyTheme.Fonts.caption)
                    .padding(.horizontal, DesignTokens.Spacing.lg)
            }
            Spacer()
        }
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
        .padding(.top, DesignTokens.Spacing.md)
        .readableColumn()
        .onAppear { isFocused = true }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    RenameGroupChatSheet(viewModel: dependencies.makeRenameGroupChatViewModel(
        for: MockGroupChatFixtures.fridayPadel(now: .now)) { _ in },
                         errorCenter: dependencies.errorCenter)
}
#endif
