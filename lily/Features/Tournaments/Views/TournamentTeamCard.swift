import SwiftUI

/// Where the caller's team will draw while a previewed detail loads (the cache held nothing for it yet): the section
/// and a card of a short roster's height, so the page below starts close to where it will stand instead of being
/// pushed down by a card arriving from nowhere.
struct TournamentTeamPlaceholder: View {
    var body: some View {
        DetailSection(title: AppBranding.Tournaments.yourTeam) {
            GlassCard {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: DesignTokens.Layout.teamCardPlaceholderHeight)
            }
        }
    }
}

/// The caller's own team on the tournament detail, with everything its captain needs in one card: the name with the
/// seed, the roster count, the members (the captain marked, a real teammate's row opening their profile), a menu on
/// every other member for the captain or the organiser (remove from team, until the tournament starts), and under
/// the roster the team's actions, each a quiet capsule on centred rows while registration is open: invite and add by
/// name while the team has room, and Change captain, which lists the teammates the captaincy can go to. A hand-added
/// member has no account: their row opens no profile and never takes the captaincy.
struct TournamentTeamCard: View {
    let entry: TournamentEntry
    let viewModel: TournamentDetailViewModel
    let teamSize: Int
    let onInvite: () -> Void
    let onAddPlayer: () -> Void
    let onConfirm: (TournamentConfirmation) -> Void

    private typealias Copy = AppBranding.Tournaments

    private var manages: Bool { viewModel.mayManage(entry) }

    var body: some View {
        DetailSection(title: Copy.yourTeam) {
            GlassCard {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                    HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Spacing.sm) {
                        Text(entry.name).font(LilyTheme.Fonts.itemTitle)
                        Spacer(minLength: DesignTokens.Spacing.sm)
                        Text(Copy.seed(entry.seed))
                            .lilyChip(.regular)
                            .fixedSize()
                    }
                    Text(Copy.players(entry.memberCount, of: teamSize))
                        .font(LilyTheme.Fonts.caption)
                        .foregroundStyle(.secondary)
                    ForEach(entry.members, id: \.userId) { member in
                        row(for: member)
                    }
                    actions
                }
            }
            // A container's identifier would otherwise stamp every row; the rows keep theirs.
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.tournamentTeamCard)
        }
    }

    /// A real member is the shared person row (their profile behind it); a hand-added one draws the same shape with
    /// nowhere to go. The management menu sits beside the row, outside its link.
    @ViewBuilder private func row(for member: EntryMember) -> some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            if member.isManual {
                manualRow(for: member)
            } else {
                PersonRow(userID: member.userId,
                          displayName: member.displayName,
                          isSelf: viewModel.isSelf(member.userId),
                          identifier: AccessibilityIdentifiers.participantRow(member.userId),
                          deleted: member.deleted) {
                    captainChip(for: member)
                }
            }
            if viewModel.mayRemovePlayers(from: entry), !viewModel.isSelf(member.userId) {
                menu(for: member)
            }
        }
    }

    private func manualRow(for member: EntryMember) -> some View {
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
    }

    @ViewBuilder private func captainChip(for member: EntryMember) -> some View {
        if entry.isCaptain(member.userId) {
            Label(Copy.captain, systemImage: DesignTokens.Symbols.captain)
                .lilyChip(.regular)
        }
    }

    /// Remove, for anyone but the caller until the tournament starts; it asks first.
    private func menu(for member: EntryMember) -> some View {
        Menu {
            Button(Copy.removeFromTeam, systemImage: DesignTokens.Symbols.delete, role: .destructive) {
                onConfirm(.removePlayer(member, entryID: entry.id))
            }
            .accessibilityIdentifier(AccessibilityIdentifiers.tournamentRemovePlayer)
        } label: {
            Image(systemName: DesignTokens.Symbols.more)
                .font(.body)
                .foregroundStyle(.secondary)
                .frame(minWidth: DesignTokens.Layout.controlHeight, minHeight: DesignTokens.Layout.controlHeight)
                .contentShape(.rect)
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.tournamentMemberMenu(member.userId))
    }

    /// What the caller can do with the team, on centred rows under the roster: invite and add by name while it has
    /// a seat left, and the captaincy's hand-over while a teammate can take it. Nothing draws for a caller who
    /// manages nothing here.
    @ViewBuilder private var actions: some View {
        let candidates = viewModel.captainCandidates(in: entry)
        let hasSeat = manages && !entry.isFull(teamSize: teamSize)
        if hasSeat || !candidates.isEmpty {
            FlowLayout(centersRows: true) {
                if hasSeat, viewModel.mayInvitePlayers(to: entry) {
                    Button(action: onInvite) { actionLabel(Copy.invitePlayers) }
                        .teamAction()
                        .accessibilityIdentifier(AccessibilityIdentifiers.tournamentTeamInvite(entry.id))
                }
                if hasSeat {
                    Button(action: onAddPlayer) { actionLabel(Copy.addPlayer) }
                        .teamAction()
                        .accessibilityIdentifier(AccessibilityIdentifiers.tournamentAddPlayer)
                }
                if !candidates.isEmpty {
                    captainMenu(candidates)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, DesignTokens.Spacing.sm)
        }
    }

    /// The teammates the captaincy can go to; picking one asks first.
    private func captainMenu(_ candidates: [EntryMember]) -> some View {
        Menu {
            ForEach(candidates, id: \.userId) { member in
                Button(member.displayName) { onConfirm(.makeCaptain(member, entryID: entry.id)) }
                    .accessibilityIdentifier(AccessibilityIdentifiers.tournamentMakeCaptain(member.userId))
            }
        } label: {
            actionLabel(Copy.changeCaptain)
        }
        .teamAction()
        .accessibilityIdentifier(AccessibilityIdentifiers.tournamentChangeCaptain)
    }

    /// A card action's title, lighter than a screen's button: the capsule sits among the roster's body text.
    private func actionLabel(_ title: String) -> some View {
        Text(title).font(.subheadline)
    }
}

private extension View {
    /// A quiet capsule that hugs its label, the size of a row's control.
    func teamAction() -> some View {
        lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)
    }
}
