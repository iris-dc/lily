import SwiftUI

/// The group a game belongs to, as its own card under the facts, where a line inside the facts card read as one
/// more fact. The group's mark, "Group" (or "Members only" for a private
/// group's game) over its name, and the chevron; it pushes the group when it is public and live
/// (`EventGroupRef.isLinkable`), the name stands alone otherwise, since the link is withheld on purpose. The
/// tournament detail keeps the quieter `HostedInLine`.
struct HostedInCard: View {
    let group: EventGroupRef

    var body: some View {
        if group.isLinkable {
            NavigationLink(value: group) { card(linked: true) }
                .buttonStyle(.plain)
                .lilyHoverable()
                .accessibilityIdentifier(AccessibilityIdentifiers.eventHostedGroup)
        } else {
            card(linked: false)
                .accessibilityIdentifier(AccessibilityIdentifiers.eventHostedGroup)
        }
    }

    private func card(linked: Bool) -> some View {
        GlassCard {
            HStack(spacing: DesignTokens.Spacing.md) {
                AvatarCircle(systemImage: DesignTokens.Symbols.groups,
                             size: DesignTokens.Layout.avatarMedium,
                             tint: .secondary)
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                    Text(group.isPrivate ? AppBranding.Groups.membersOnly : AppBranding.Events.Create.group)
                        .font(LilyTheme.Fonts.caption)
                        .foregroundStyle(.secondary)
                    Text(group.name)
                        .font(LilyTheme.Fonts.itemTitle)
                }
                Spacer(minLength: DesignTokens.Spacing.sm)
                if linked {
                    Image(systemName: DesignTokens.Symbols.chevron)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        ContentScreen {
            HostedInCard(group: EventGroupRef(id: "g", name: "Kreuzberg Kickers", visibility: .public, isDeleted: false))
                .padding()
        }
    }
}
#endif
