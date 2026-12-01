import SwiftUI

/// One member of a team, as the Your team card and the Teams list both draw them: a member with an account is the
/// shared person row with their profile behind it, a hand-added one the same shape with nowhere to go (they have no
/// account, so no profile to open); the captain wears the chip.
struct TeamMemberRow: View {
    let member: EntryMember
    let isSelf: Bool
    let isCaptain: Bool

    var body: some View {
        if member.isManual {
            HStack(spacing: DesignTokens.Spacing.md) {
                AvatarCircle(initials: member.displayName.initials, size: DesignTokens.Layout.avatarMedium)
                Text(member.displayName)
                    .font(.body)
                    .lineLimit(1)
                Spacer(minLength: DesignTokens.Spacing.sm)
            }
            .padding(.vertical, DesignTokens.Spacing.xs)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(AccessibilityIdentifiers.participantRow(member.userId))
        } else {
            PersonRow(userID: member.userId,
                      displayName: member.displayName,
                      isSelf: isSelf,
                      identifier: AccessibilityIdentifiers.participantRow(member.userId),
                      deleted: member.deleted) {
                if isCaptain {
                    Label(AppBranding.Tournaments.captain, systemImage: DesignTokens.Symbols.captain)
                        .lilyChip(.regular)
                }
            }
        }
    }
}
