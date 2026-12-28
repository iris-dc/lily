import SwiftUI

/// Adding people to a group chat from its info screen: the caller's candidates who are not in it yet, picked like a
/// new chat's, as many as it still has room for.
struct AddGroupChatPeopleSheet: View {
    let viewModel: AddGroupChatPeopleViewModel
    let errorCenter: ErrorCenter

    private typealias Copy = AppBranding.GroupChats

    var body: some View {
        DraftSheet(viewModel: viewModel,
                   title: Copy.addPeopleTitle,
                   submitTitle: Copy.add,
                   cancelIdentifier: AccessibilityIdentifiers.addPeopleCancel,
                   submitIdentifier: AccessibilityIdentifiers.addPeopleSubmit,
                   errorCenter: errorCenter) { model in
            VStack(spacing: 0) {
                // Why the other rows take no tap, once the chat has no room for more.
                if model.picker.isFull {
                    Text(Copy.hint(for: .tooManyPeople))
                        .font(LilyTheme.Fonts.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, DesignTokens.Layout.screenMargin + DesignTokens.Spacing.lg)
                        .padding(.top, DesignTokens.Spacing.md)
                }
                PeoplePickList(picker: model.picker)
            }
            .readableColumn()
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    AddGroupChatPeopleSheet(viewModel: dependencies.makeAddGroupChatPeopleViewModel(
        for: MockGroupChatFixtures.fridayPadel(now: .now)) { _ in },
                            errorCenter: dependencies.errorCenter)
}
#endif
