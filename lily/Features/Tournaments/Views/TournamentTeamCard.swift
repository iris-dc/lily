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
/// seed, the roster count, the members (the captain marked, a real teammate's row opening their profile), on every
/// teammate who can take it a "Make captain" button while registration is open, a menu on every other member for
/// the captain or the organiser (remove from team, until the tournament starts), and under the roster the invite
/// and add-by-name buttons, quiet capsules on centred rows while the team has room. A hand-added member has no
/// account: their row opens no profile and never takes the captaincy.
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
                    roster
                    actions
                }
            }
            // A container's identifier would otherwise stamp every row; the rows keep theirs.
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.tournamentTeamCard)
        }
    }

    /// The members, each with what the caller may do to them beside the row, outside its link: "Make captain" on a
    /// teammate who can take it, then the management menu. Where a name, the button and the menu do not fit on one
    /// line (a long name, a longer language, a large text size) the button drops under the name on every row, so
    /// the roster keeps one shape and no name is squeezed out.
    private var roster: some View {
        ViewThatFits(in: .horizontal) {
            rows(captainButtonBeside: true)
            rows(captainButtonBeside: false)
        }
    }

    private func rows(captainButtonBeside beside: Bool) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            ForEach(entry.members, id: \.userId) { member in
                row(for: member, captainButtonBeside: beside)
            }
        }
    }

    @ViewBuilder private func row(for member: EntryMember, captainButtonBeside beside: Bool) -> some View {
        let offersCaptaincy = viewModel.mayMakeCaptain(member, in: entry)
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: DesignTokens.Spacing.sm) {
                person(member)
                if offersCaptaincy, beside {
                    // At its own width: the line was chosen because everything fits on it.
                    makeCaptainButton(for: member).fixedSize()
                }
                removalMenu(for: member)
            }
            if offersCaptaincy, !beside {
                makeCaptainButton(for: member)
                    .padding(.leading, DesignTokens.Layout.avatarMedium + DesignTokens.Spacing.md)
            }
        }
    }

    /// A real member is the shared person row (their profile behind it); a hand-added one draws the same shape with
    /// nowhere to go.
    @ViewBuilder private func person(_ member: EntryMember) -> some View {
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
    }

    @ViewBuilder private func removalMenu(for member: EntryMember) -> some View {
        if viewModel.mayRemovePlayers(from: entry), !viewModel.isSelf(member.userId) {
            menu(for: member)
        }
    }

    /// The hand-over, on the person it goes to; it asks first. VoiceOver hears whose button it is.
    private func makeCaptainButton(for member: EntryMember) -> some View {
        Button {
            onConfirm(.makeCaptain(member, entryID: entry.id))
        } label: {
            Text(Copy.makeCaptainAction)
                .font(.footnote)
                .lineLimit(1)
        }
        .lilyGlassButton(sizing: .fitted, controlSize: .small, labelColor: .lilyInk)
        .accessibilityLabel("\(Copy.makeCaptainAction), \(member.displayName)")
        .accessibilityIdentifier(AccessibilityIdentifiers.tournamentMakeCaptain(member.userId))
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

    /// Invite and add by name, on centred rows under the roster, while the caller manages the team and it has a
    /// seat left; on a full team the roster count above says why they are gone.
    @ViewBuilder private var actions: some View {
        if manages, !entry.isFull(teamSize: teamSize) {
            FlowLayout(centersRows: true) {
                if viewModel.mayInvitePlayers(to: entry) {
                    Button(action: onInvite) { actionLabel(Copy.invitePlayers) }
                        .teamAction()
                        .accessibilityIdentifier(AccessibilityIdentifiers.tournamentTeamInvite(entry.id))
                }
                Button(action: onAddPlayer) { actionLabel(Copy.addPlayer) }
                    .teamAction()
                    .accessibilityIdentifier(AccessibilityIdentifiers.tournamentAddPlayer)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, DesignTokens.Spacing.sm)
        }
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
