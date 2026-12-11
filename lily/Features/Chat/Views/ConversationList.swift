import SwiftUI

/// The caller's conversations: the inbox pinned first, then the rooms (group rooms and direct conversations together,
/// most recently active first), with a long press on a room offering Clear chat or Delete chat for anyone who may
/// chat, asked here before anything is sent. Pull-to-refresh reloads the rooms and the inbox. The container decides
/// what a tap does (push on a compact width, select on a regular one) and which row is selected, so the Chats stack
/// and the split view share one list.
struct ConversationList: View {
    let dependencies: AppDependencies
    /// The row drawn as selected (the split view's detail); `nil` on a compact width, where nothing stays selected.
    let selection: ConversationSelection?
    let onOpenInbox: () -> Void
    let onOpenRoom: (SportGroup) -> Void
    /// The room awaiting the caller's word on a clear; `nil` while nothing is asked.
    @State private var clearing: SportGroup?

    private typealias Copy = AppBranding.Chats

    private var myGroups: MyGroupsStore { dependencies.myGroups }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                InboxRow(inbox: dependencies.inbox, isSelected: selection == .inbox, onOpen: onOpenInbox)
                    .padding(.horizontal, DesignTokens.Layout.screenMargin)
                AvatarRowDivider()
                rooms
                    .arrivalFade(on: roomsState)
            }
            .padding(.vertical, DesignTokens.Spacing.md)
            .padding(.bottom, DesignTokens.Spacing.xxl)
        }
        .refreshable {
            await myGroups.reload()
            await dependencies.inbox.reload()
        }
        .chatClearConfirmation(for: $clearing) { group in
            Task { await dependencies.makeChatHistoryClearer().clear(group) }
        }
    }

    /// What stands under the inbox row. Chats draws rooms of every kind, so emptiness is judged on all of Mine; the
    /// rooms kept from the last run are an answer, shown from the first frame while Mine is asked again, and a
    /// reload over an empty answer changes nothing on screen.
    static func roomsState(of myGroups: MyGroupsStore) -> ListState {
        ListState(isInitialLoad: myGroups.isInitialLoad, isEmpty: myGroups.groups.isEmpty, loadFailed: myGroups.loadFailed)
    }

    private var roomsState: ListState { Self.roomsState(of: myGroups) }

    @ViewBuilder private var rooms: some View {
        switch roomsState {
        case .content:
            GroupRowList(groups: myGroups.groups,
                         unread: dependencies.unreadCenter,
                         selectedID: selectedRoomID,
                         rowMenu: rowMenu,
                         onOpen: onOpenRoom)
        case .loading:
            LoadingSpace()
                .frame(maxWidth: .infinity)
                .padding(.vertical, DesignTokens.Spacing.lg)
        case .empty, .failed:
            noRooms
        }
    }

    private var selectedRoomID: String? {
        if case .room(let id) = selection { return id }
        return nil
    }

    /// What a long press on a room offers: the clear or delete item, for anyone who may chat; the room has no menu.
    @ViewBuilder private func rowMenu(for group: SportGroup) -> some View {
        if GroupAccess(group: group, userID: dependencies.identity.currentUserID).canChat {
            ChatClearMenuItem(group: group) { clearing = group }
        }
    }

    /// Nothing to chat in yet: the way out is a group, and groups are found on Explore.
    private var noRooms: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            Text(myGroups.loadFailed ? AppBranding.Home.groupsLoadFailed : Copy.noRooms)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if !myGroups.loadFailed {
                Button(Copy.noRoomsAction) { dependencies.navigation.selectedTab = .explore }
                    .lilyGlassButton(sizing: .fitted, labelColor: .lilyInk)
            }
        }
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
        .padding(.vertical, DesignTokens.Spacing.lg)
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    ContentScreen {
        ConversationList(dependencies: dependencies,
                         selection: .room(id: MockGroupFixtures.kickersID),
                         onOpenInbox: {},
                         onOpenRoom: { _ in })
    }
}
