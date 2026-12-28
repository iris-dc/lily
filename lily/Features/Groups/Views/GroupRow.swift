import SwiftUI

/// One of the caller's groups as a conversation row: the group's mark, its name with the visibility glyph, a caption
/// with the member count, type and recent activity, and the unread dot. A direct conversation is a person row: the
/// other person's mark and name, no glyph, "Direct message" as the caption. A group chat wears no glyph either: it is
/// always private, so a lock would say nothing.
struct GroupRow: View {
    let group: SportGroup
    /// From `UnreadCenter`, which the live connection and the open chat keep current between Mine loads.
    let hasUnread: Bool

    var body: some View {
        if let counterpart = group.counterpart {
            GroupRowContent(name: counterpart.displayName,
                            visibility: nil,
                            caption: caption,
                            hasUnread: hasUnread,
                            isPerson: true,
                            photo: counterpart.avatar)
        } else {
            GroupRowContent(name: group.name,
                            visibility: group.isGroupChat ? nil : group.visibility,
                            caption: caption,
                            hasUnread: hasUnread,
                            avatarSymbol: group.avatarSymbol)
        }
    }

    private var caption: String {
        group.caption(suffix: group.isActive(on: .now) ? AppBranding.Groups.activeTodayCaption : nil)
    }
}

/// The row itself, from the fields a row needs, so a group known only as a summary (a profile's "Groups in common")
/// draws the same as one of the caller's own. A person gets the accent mark every avatar that stands for one person
/// carries (the roster, the profile) where a group's is the secondary, and no glyph after the name; a tournament's room
/// draws the trophy in its mark instead of initials.
struct GroupRowContent: View {
    let name: String
    /// The glyph after the name; `nil` for a person.
    let visibility: GroupVisibility?
    let caption: String
    let hasUnread: Bool
    var isPerson = false
    /// The person's photo, when they have one.
    var photo: RemotePhoto?
    /// Drawn in the mark instead of the initials (a tournament's trophy).
    var avatarSymbol: String?
    /// The mark's tint when it is not a person's: `.sport` for a game's type, the secondary otherwise.
    var markTint: AvatarCircle.Tint = .secondary

    var body: some View {
        ConversationRow(caption: caption, hasUnread: hasUnread, avatar: avatar) {
            title
        }
    }

    private var avatar: AvatarCircle {
        if isPerson {
            AvatarCircle(initials: name.initials, size: DesignTokens.Layout.avatarMedium, photo: photo)
        } else {
            AvatarCircle(initials: name.initials,
                         systemImage: avatarSymbol,
                         size: DesignTokens.Layout.avatarMedium,
                         tint: markTint)
        }
    }

    @ViewBuilder private var title: some View {
        if let visibility {
            Label(name, systemImage: visibility.symbolName)
                .labelStyle(.titleThenIcon)
        } else {
            Text(name)
        }
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        VStack {
            ForEach(MockGroupFixtures.make(now: .now).prefix(3)) { GroupRow(group: $0, hasUnread: $0.hasUnread) }
        }
        .padding()
    }
}
#endif
