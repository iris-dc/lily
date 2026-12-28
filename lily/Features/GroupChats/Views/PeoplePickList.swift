import SwiftUI

/// A group chat's people picker: the caller's candidates under a name search, each row tapped in or out
/// (`PeoplePicker`), in the states every people sheet shares (`CandidateListView`).
struct PeoplePickList: View {
    @Bindable var picker: PeoplePicker

    var body: some View {
        CandidateListView(content: picker.content,
                          candidates: picker.visible,
                          query: $picker.query,
                          showsSearch: picker.showsSearch,
                          emptyTitle: AppBranding.GroupChats.emptyTitle,
                          onRetry: { Task { await picker.load() } },
                          row: { candidate in
                              PeoplePickRow(candidate: candidate,
                                            isPicked: picker.isPicked(candidate),
                                            isEnabled: picker.canToggle(candidate)) {
                                  picker.toggle(candidate)
                              }
                          })
    }
}

/// One person who may be picked: their mark, their name, what the caller shares with them and the pick's mark; the
/// whole row is the button. A row that no longer fits (the chat is full) takes no tap and dims as a disabled button does.
struct PeoplePickRow: View {
    let candidate: InviteCandidate
    let isPicked: Bool
    let isEnabled: Bool
    let onToggle: () -> Void

    private typealias Symbols = DesignTokens.Symbols

    var body: some View {
        Button(action: onToggle) {
            ConversationRow(caption: candidate.caption,
                            avatar: AvatarCircle(initials: candidate.displayName.initials,
                                                 size: DesignTokens.Layout.avatarMedium),
                            title: { Text(candidate.displayName) },
                            trailing: { mark })
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .accessibilityAddTraits(isPicked ? .isSelected : [])
        .accessibilityIdentifier(AccessibilityIdentifiers.peoplePick(candidate.userId))
    }

    /// The accent goes on the mark, never on the name beside it.
    private var mark: some View {
        Image(systemName: isPicked ? Symbols.picked : Symbols.pickable)
            .font(.title2)
            .foregroundStyle(isPicked ? Color.lilyAccent : Color.secondary)
            .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        VStack(spacing: 0) {
            PeoplePickRow(candidate: InviteCandidate(userId: "u-1",
                                                     displayName: "Marta",
                                                     via: .group,
                                                     viaName: "Kreuzberg Kickers"),
                          isPicked: true,
                          isEnabled: true) {}
            PeoplePickRow(candidate: InviteCandidate(userId: "u-2",
                                                     displayName: "Priya",
                                                     via: .event,
                                                     viaName: "Sunrise yoga"),
                          isPicked: false,
                          isEnabled: true) {}
        }
        .padding()
    }
}
#endif
