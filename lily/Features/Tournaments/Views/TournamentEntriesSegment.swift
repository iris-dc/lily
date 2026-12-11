import SwiftUI

/// The Players (or Teams) segment of a tournament's detail: every entry in seed order, each person opening their
/// profile, "Join team" on a team with room while the caller may still enter, and "Remove entry" for the organiser.
/// The caller's own team is managed on the detail's Your team card, not here.
struct TournamentEntriesSegment: View {
    let viewModel: TournamentDetailViewModel
    let detail: TournamentDetail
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
                EntryRow(entry: entry, viewModel: viewModel, teamSize: detail.tournament.teamSize)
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
/// the members as person rows under it, and "Join team" while the caller may still enter it.
struct EntryRow: View {
    let entry: TournamentEntry
    let viewModel: TournamentDetailViewModel
    let teamSize: Int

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
                    TeamMemberRow(member: member,
                                  isSelf: viewModel.isSelf(member.userId),
                                  isCaptain: entry.isCaptain(member.userId))
                }
                if viewModel.canJoin(entry) {
                    joinButton
                }
            }
        }
        // A container's identifier would otherwise stamp every row; the rows keep theirs.
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.entryRow(entry.id))
    }

    private var seedChip: some View {
        Text(Copy.seed(entry.seed))
            .lilyChip()
            .fixedSize()
    }

    private var joinButton: some View {
        AsyncButton(Copy.joinTeam) { await viewModel.joinTeam(entry) }
            .lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)
            .accessibilityIdentifier(AccessibilityIdentifiers.tournamentJoinTeam(entry.id))
    }
}

/// One vertical footprint for whatever stands in the segment's slot: the room a preview keeps and the empty entries
/// line share it, so the participation control below keeps its place when the fetch answers with nobody in.
struct TournamentSegmentSlot<Content: View>: View {
    var alignment: Alignment = .center
    @ViewBuilder let content: Content

    var body: some View {
        ZStack(alignment: alignment) {
            // Hidden copies of the slot's taller occupants fix one floor; the failed preview's Try again measures
            // tallest, and the room a preview keeps is smaller than either.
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

/// What stands under the opener's copy where the fetch will bring the rest: the room kept for it, or Try again
/// fading into it once the fetch failed.
struct TournamentPreviewRoom: View {
    let loadFailed: Bool
    let onRetry: () -> Void

    var body: some View {
        Group {
            if loadFailed {
                Button(AppBranding.Groups.tryAgain, action: onRetry)
                    .lilyGlassButton(sizing: .fitted)
            } else {
                LoadingSpace()
            }
        }
        .arrivalFade(on: loadFailed)
    }
}
