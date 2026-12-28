import SwiftUI

/// Starting a group chat from the Chats tab: its name, then the people to put in it, picked from the ones the caller
/// shares a group or a game with. Create opens once the name is valid and enough people are picked; the line under
/// the name says what is still missing.
struct NewGroupChatSheet: View {
    let viewModel: NewGroupChatViewModel
    let errorCenter: ErrorCenter

    var body: some View {
        DraftSheet(viewModel: viewModel,
                   title: AppBranding.GroupChats.newChat,
                   submitTitle: AppBranding.GroupChats.create,
                   cancelIdentifier: AccessibilityIdentifiers.newChatCancel,
                   submitIdentifier: AccessibilityIdentifiers.newChatCreate,
                   errorCenter: errorCenter) { model in
            NewGroupChatForm(viewModel: model)
        }
    }
}

private struct NewGroupChatForm: View {
    @Bindable var viewModel: NewGroupChatViewModel

    private typealias Copy = AppBranding.GroupChats

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                TextField(Copy.namePrompt, text: $viewModel.name)
                    .textInputAutocapitalization(.sentences)
                    .submitLabel(.done)
                    .accessibilityIdentifier(AccessibilityIdentifiers.newChatName)
                    .lilyField()
                status
                    .font(LilyTheme.Fonts.caption)
                    .padding(.horizontal, DesignTokens.Spacing.lg)
                    .accessibilityIdentifier(AccessibilityIdentifiers.newChatStatus)
            }
            .padding(.horizontal, DesignTokens.Layout.screenMargin)
            .padding(.top, DesignTokens.Spacing.md)
            PeoplePickList(picker: viewModel.picker)
        }
        .readableColumn()
    }

    /// What is still missing, or how the picking stands; only a name typed wrong wears the hint's mark.
    @ViewBuilder private var status: some View {
        switch viewModel.status {
        case .nameIssue(let issue): ValidationHint(Copy.hint(for: issue))
        case .needsPeople: note(Copy.hint(for: .tooFewPeople))
        case .needsName: note(Copy.hint(for: .nameTooShort))
        case .full: note(Copy.hint(for: .tooManyPeople))
        case .picked(let count): note(Copy.picked(count))
        }
    }

    private func note(_ text: String) -> some View {
        Text(text).foregroundStyle(.secondary)
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    NewGroupChatSheet(viewModel: dependencies.makeNewGroupChatViewModel { _ in }, errorCenter: dependencies.errorCenter)
}
#endif
