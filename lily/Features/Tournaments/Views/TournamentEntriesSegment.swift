import SwiftUI

/// The Players (or Teams) segment of a tournament's detail: every entry in seed order, each person opening their
/// profile, "Join team" on a team with room while the caller may still enter, and "Remove entry" for the organiser.
struct TournamentEntriesSegment: View {
    let viewModel: TournamentDetailViewModel
    let detail: TournamentDetail
    /// Opens the invite sheet from the caller's own team's "Invite players".
    let onInvite: () -> Void
    let onRemove: (TournamentEntry) -> Void

    private typealias Copy = AppBranding.Tournaments

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            if detail.registeredEntries.isEmpty {
                TournamentSegmentSlot(alignment: .leading) {
                    Text(Copy.noEntries)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            ForEach(detail.registeredEntries) { entry in
                EntryRow(entry: entry, viewModel: viewModel, teamSize: detail.tournament.teamSize, onInvite: onInvite)
                    .contextMenu {
                        if viewModel.permissions.canRemoveEntries {
                            Button(Copy.removeEntry, systemImage: DesignTokens.Symbols.delete, role: .destructive) {
                                onRemove(entry)
                            }
                        }
                    }
            }
        }
    }
}

/// One entry: a person's row for an individual tournament; for a team, its name with the seed and "N of M players",
/// the members as person rows under it, "Join team" while the caller may still enter it, and "Invite players" on the
/// caller's own team while it has room.
struct EntryRow: View {
    let entry: TournamentEntry
    let viewModel: TournamentDetailViewModel
    let teamSize: Int
    let onInvite: () -> Void

    private typealias Copy = AppBranding.Tournaments

    var body: some View {
        if teamSize > 1 {
            team
        } else if let player = entry.members.first {
            PersonRow(userID: player.userId,
                      displayName: player.displayName,
                      isSelf: viewModel.isSelf(player.userId),
                      identifier: AccessibilityIdentifiers.entryRow(entry.id),
                      deleted: player.deleted) {
                seedChip
            }
        }
    }

    private var team: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Spacing.sm) {
                    Text(entry.name).font(LilyTheme.Fonts.itemTitle)
                    Spacer(minLength: DesignTokens.Spacing.sm)
                    seedChip
                }
                Text(Copy.players(entry.memberCount, of: teamSize))
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
                ForEach(entry.members, id: \.userId) { member in
                    PersonRow(userID: member.userId,
                              displayName: member.displayName,
                              isSelf: viewModel.isSelf(member.userId),
                              identifier: AccessibilityIdentifiers.participantRow(member.userId),
                              deleted: member.deleted) {
                        if entry.isCaptain(member.userId) {
                            Label(Copy.captain, systemImage: DesignTokens.Symbols.captain).lilyChip(.regular)
                        }
                    }
                }
                if viewModel.canJoin(entry) {
                    joinButton
                }
                if viewModel.mayInvitePlayers(to: entry) {
                    inviteButton
                }
            }
        }
        // A container's identifier would otherwise stamp every row; the rows keep theirs.
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.entryRow(entry.id))
    }

    private var seedChip: some View {
        Text(Copy.seed(entry.seed))
            .lilyChip(.regular)
            .fixedSize()
    }

    private var joinButton: some View {
        BusyButton(Copy.joinTeam, isBusy: viewModel.isBusy, showsSpinner: false) { await viewModel.joinTeam(entry) }
            .lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)
            .accessibilityIdentifier(AccessibilityIdentifiers.tournamentJoinTeam(entry.id))
    }

    private var inviteButton: some View {
        Button(Copy.invitePlayers, action: onInvite)
            .lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)
            .accessibilityIdentifier(AccessibilityIdentifiers.tournamentTeamInvite(entry.id))
    }
}

/// One vertical footprint for whatever stands in the segment's slot: the preview's spinner and the empty entries line
/// share it, so the participation control below keeps its place when the fetch answers with nobody in.
struct TournamentSegmentSlot<Content: View>: View {
    var alignment: Alignment = .center
    @ViewBuilder let content: Content

    var body: some View {
        ZStack(alignment: alignment) {
            // Hidden copies of the slot's occupants fix one floor; the failed preview's Try again measures tallest.
            ProgressView()
                .hidden()
            Text(AppBranding.Tournaments.noEntries)
                .font(.subheadline)
                .hidden()
            Button(AppBranding.Groups.tryAgain) {}
                .lilyGlassButton(sizing: .fitted)
                .hidden()
            content
        }
        .frame(maxWidth: .infinity, alignment: alignment)
        .padding(.vertical, DesignTokens.Spacing.xl)
    }
}
