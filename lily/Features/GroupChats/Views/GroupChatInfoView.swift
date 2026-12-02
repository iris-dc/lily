import SwiftUI

/// A group chat's info screen, reached from the chat's info button: its mark, name and size on top, the members with
/// the removals the owner has on each row, the people to add in the pinned bar (with Open chat when the screen was
/// not reached from the chat), and the menu that manages the chat: rename, report, leave, delete. The view model
/// decides what the caller may do; this draws it and hosts the sheets and confirmations.
struct GroupChatInfoView: View {
    @State private var viewModel: GroupChatInfoViewModel
    @State private var members: MembersViewModel
    @State private var presentedSheet: InfoSheet?
    @State private var confirmation: GroupConfirmation?
    private let dependencies: AppDependencies
    @Environment(\.dismiss) private var dismiss

    private typealias Copy = AppBranding.GroupChats

    private enum InfoSheet: String, Identifiable {
        case addPeople, rename, report

        var id: String { rawValue }
    }

    /// Where Mine stands: a reload bumps `loads`, a sibling's write `changes`; either moves the screen's refresh.
    private struct StoreKey: Hashable {
        let changes: Int
        let loads: Int
    }

    /// What the bar draws, as one value: a change animates its reshuffle.
    private struct BarKey: Equatable {
        let canAddPeople: Bool
        let showsChat: Bool
    }

    init(viewModel: GroupChatInfoViewModel, dependencies: AppDependencies) {
        _viewModel = State(initialValue: viewModel)
        _members = State(initialValue: dependencies.makeMembersViewModel(for: viewModel.chat, onChange: viewModel.accept))
        self.dependencies = dependencies
    }

    private var chat: SportGroup { viewModel.chat }

    var body: some View {
        @Bindable var detail = viewModel.detail
        return ContentScreen {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                    DetailHeader(symbolName: DesignTokens.Symbols.groupChat,
                                 tint: .secondary,
                                 title: chat.name,
                                 caption: chat.caption())
                    DetailSection(title: AppBranding.Groups.membersSection) {
                        MembersList(viewModel: members) { confirmation = $0 }
                    }
                }
                .padding(DesignTokens.Layout.detailMargin)
                .readableColumn()
                .detailMorph(on: chat)
            }
            .refreshable { await members.load() }
        }
        .navigationTitle(chat.name)
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
        .safeAreaInset(edge: .bottom) { actionBar }
        .chatDestination(item: $detail.openedChat, dependencies: dependencies)
        .toolbar {
            if viewModel.showsMenu {
                ToolbarItem(placement: .topBarTrailing) { menu }
            }
        }
        // A Mine reload or a live update under the open screen: the header and the actions follow the fresh chat.
        .task(id: StoreKey(changes: dependencies.groupChanges.version, loads: dependencies.myGroups.loadVersion)) {
            viewModel.refreshFromStore()
        }
        .onChange(of: chat) { _, chat in members.update(group: chat) }
        // Left or deleted here, or found gone: there is nothing left to show.
        .onChange(of: viewModel.hasEnded || viewModel.detail.isGone) { _, isOver in
            if isOver { dismiss() }
        }
        .sheet(item: $presentedSheet) { sheet(for: $0) }
        .alert(item: $confirmation,
               title: title(for:),
               actions: { confirmation in
                   confirmationButton(for: confirmation)
                   Button(AppBranding.Forms.cancel, role: .cancel) {}
               },
               message: { _ in })
    }

    /// What a member does in the chat: add people, and open the chat when this screen was not reached from it. The
    /// chat is the primary where it shows; else adding people is. A caller offered neither gets no bar.
    private var actionBar: some View {
        Group {
            if viewModel.detail.showsOpenChat {
                DetailActionBar {
                    if viewModel.canAddPeople {
                        Button {
                            presentedSheet = .addPeople
                        } label: {
                            Image(systemName: DesignTokens.Symbols.addPeople)
                        }
                        .lilyGlassIconButton()
                        .accessibilityLabel(Copy.addPeople)
                        .accessibilityIdentifier(AccessibilityIdentifiers.groupChatAddPeople)
                        .detailBarIconTransition()
                    }
                } primary: {
                    Button {
                        viewModel.detail.openChat()
                    } label: {
                        DetailBarPrimaryLabel(title: AppBranding.Groups.openChat, systemImage: DesignTokens.Symbols.chat)
                    }
                    .lilyProminentButton()
                    .accessibilityLabel(AppBranding.Groups.openChat)
                    .accessibilityIdentifier(AccessibilityIdentifiers.groupChatOpenChat)
                }
            } else if viewModel.canAddPeople {
                DetailActionBar {} primary: {
                    Button {
                        presentedSheet = .addPeople
                    } label: {
                        DetailBarPrimaryLabel(title: Copy.addPeople, systemImage: DesignTokens.Symbols.addPeople)
                    }
                    .lilyProminentButton()
                    .accessibilityLabel(Copy.addPeople)
                    .accessibilityIdentifier(AccessibilityIdentifiers.groupChatAddPeople)
                }
            }
        }
        .detailMorph(on: BarKey(canAddPeople: viewModel.canAddPeople, showsChat: viewModel.detail.showsOpenChat))
    }

    /// Managing the chat, the destructive items last; only what the caller may do appears.
    private var menu: some View {
        Menu {
            if viewModel.canRename {
                Button(Copy.rename, systemImage: DesignTokens.Symbols.edit) { presentedSheet = .rename }
                    .accessibilityIdentifier(AccessibilityIdentifiers.groupChatRename)
            }
            if viewModel.canReport {
                Button(Copy.report, systemImage: DesignTokens.Symbols.report) { presentedSheet = .report }
            }
            if viewModel.canLeave {
                Button(Copy.leave, systemImage: DesignTokens.Symbols.leave, role: .destructive) { confirmation = .leave }
                    .accessibilityIdentifier(AccessibilityIdentifiers.groupChatLeave)
            }
            if viewModel.canDelete {
                Button(Copy.delete, systemImage: DesignTokens.Symbols.delete, role: .destructive) { confirmation = .delete }
                    .accessibilityIdentifier(AccessibilityIdentifiers.groupChatDelete)
            }
        } label: {
            Label(Copy.more, systemImage: DesignTokens.Symbols.more)
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.groupChatMore)
    }

    @ViewBuilder private func sheet(for sheet: InfoSheet) -> some View {
        switch sheet {
        case .addPeople:
            AddGroupChatPeopleSheet(viewModel: dependencies.makeAddGroupChatPeopleViewModel(for: chat, onChange: accept),
                                    errorCenter: dependencies.errorCenter)
        case .rename:
            RenameGroupChatSheet(viewModel: dependencies.makeRenameGroupChatViewModel(for: chat, onChange: viewModel.accept),
                                 errorCenter: dependencies.errorCenter)
        case .report:
            ReportSheet(viewModel: dependencies.makeReportViewModel(for: viewModel.detail.reportTarget, title: Copy.report),
                        errorCenter: dependencies.errorCenter)
        }
    }

    /// People were added: the chat's count follows, and the roster is read again for their rows.
    private func accept(_ updated: SportGroup) {
        viewModel.accept(updated)
        Task { await members.load() }
    }

    private func title(for confirmation: GroupConfirmation) -> String {
        switch confirmation {
        case .leave: AppBranding.Groups.leaveConfirmation(groupName: chat.name)
        case .delete: Copy.deleteConfirmation
        case .remove(let member), .ban(let member): Copy.removeConfirmation(memberName: member.displayName)
        }
    }

    private func confirmationButton(for confirmation: GroupConfirmation) -> some View {
        Button(role: .destructive) {
            Task { await run(confirmation) }
        } label: {
            Text(buttonTitle(for: confirmation))
        }
    }

    private func buttonTitle(for confirmation: GroupConfirmation) -> String {
        switch confirmation {
        case .leave: Copy.leave
        case .delete: Copy.delete
        case .remove, .ban: AppBranding.remove
        }
    }

    /// A chat keeps no bans, so the roster never asks for one; a removal is all a row can ask.
    private func run(_ confirmation: GroupConfirmation) async {
        switch confirmation {
        case .leave: await viewModel.leave()
        case .delete: await viewModel.delete()
        case .remove(let member), .ban(let member): await members.perform(.remove, on: member)
        }
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        GroupChatInfoView(viewModel: dependencies.makeGroupChatInfoViewModel(for: MockGroupChatFixtures.fridayPadel(now: .now),
                                                                             context: .fromChat),
                          dependencies: dependencies)
    }
}
