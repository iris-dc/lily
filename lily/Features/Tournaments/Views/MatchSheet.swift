import SwiftUI

/// One match, from its cell: both sides and where the match stands, then what the caller may do (`MatchActions`): a
/// side types and reports a score, or confirms or disputes the score the other side reported; the organiser records a
/// score (final at once), confirms a reported one, gives a walkover to either side or sets the time and place
/// (`MatchScheduleView`, pushed in this sheet's stack), and corrects a result that stands with the same score fields
/// and the same walkover menu. Everyone else reads. Closes once a write went through; the detail behind it already
/// shows the answer. The score rules are `MatchScoreDraft`'s.
struct MatchSheet: View {
    let viewModel: TournamentDetailViewModel
    let matchID: String
    let errorCenter: ErrorCenter
    @State private var scores: MatchScoreDraft
    @Environment(\.dismiss) private var dismiss

    private typealias Copy = AppBranding.Tournaments.Match

    init(viewModel: TournamentDetailViewModel, matchID: String, errorCenter: ErrorCenter) {
        self.viewModel = viewModel
        self.matchID = matchID
        self.errorCenter = errorCenter
        _scores = State(initialValue: MatchScoreDraft(match: viewModel.detail?.match(id: matchID)))
    }

    /// The match as the detail holds it now; a write's answer changes it under the sheet.
    private var match: TournamentMatch? { viewModel.detail?.match(id: matchID) }
    private var permitsDraws: Bool { viewModel.tournament?.permitsDraws ?? false }

    var body: some View {
        NavigationStack {
            ContentScreen {
                if let match {
                    content(match, actions: viewModel.actions(for: match))
                }
            }
            .navigationTitle(Copy.title)
            .navigationBarTitleDisplayMode(.inline)
            .tint(Color.lilyAccent)
        }
        .presentationDetents([.medium, .large])
        // No Done button: the sheet closes by a swipe down (the grabber says so) or when an action lands.
        .lilyFormSheet(errorCenter: errorCenter, lockedWhile: viewModel.isBusy)
    }

    private func content(_ match: TournamentMatch, actions: MatchActions) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                if let detail = viewModel.detail {
                    MatchCell(match: match, detail: detail, showsDetails: true)
                }
                if let notice = notice(for: match, actions: actions) {
                    Text(notice)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if actions.takesScore {
                    scoreFields(match)
                }
                actionButtons(match, actions: actions)
            }
            .padding(DesignTokens.Spacing.xl)
        }
    }

    /// What the caller should know before acting: the other side's report, their own report waiting, or a dispute.
    private func notice(for match: TournamentMatch, actions: MatchActions) -> String? {
        if match.isOpenDispute { return Copy.disputedNotice }
        if actions.canCorrect { return Copy.correctionNotice }
        if actions.awaitsOtherSide { return Copy.awaitingOtherSide }
        guard actions.canConfirm, let scoreA = match.scoreA, let scoreB = match.scoreB else { return nil }
        let reporter = viewModel.detail?.entry(containing: match.reportedBy)?.name ?? viewModel.entryName(match.entryAId)
        return Copy.reported(by: reporter, score: Copy.score(scoreA, scoreB))
    }

    private func scoreFields(_ match: TournamentMatch) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            HStack(alignment: .bottom, spacing: DesignTokens.Spacing.lg) {
                scoreField(viewModel.entryName(match.entryAId),
                           text: $scores.scoreA,
                           identifier: AccessibilityIdentifiers.matchScoreA)
                Text(verbatim: Copy.scoreSeparator)
                    .font(.title2)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, DesignTokens.Spacing.md)
                scoreField(viewModel.entryName(match.entryBId),
                           text: $scores.scoreB,
                           identifier: AccessibilityIdentifiers.matchScoreB)
            }
            if scores.isDisallowedDraw(permitsDraws: permitsDraws) {
                ValidationHint(Copy.drawsNotAllowed)
                    .font(LilyTheme.Fonts.caption)
            }
        }
    }

    private func scoreField(_ name: String, text: Binding<String>, identifier: String) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Text(name)
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            TextField(String(AppConfig.Tournaments.scoreRange.lowerBound), text: text)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.center)
                .lilyField()
                .frame(width: DesignTokens.Layout.scoreFieldWidth)
                // Named by whose score it takes; the title alone would make VoiceOver say "0".
                .accessibilityLabel(name)
                .accessibilityIdentifier(identifier)
        }
    }

    @ViewBuilder private func actionButtons(_ match: TournamentMatch, actions: MatchActions) -> some View {
        if actions.canCorrect {
            correctButton(match)
        } else if actions.canRecord {
            scoreButton(Copy.record, match: match, identifier: AccessibilityIdentifiers.matchRecord)
        } else if actions.canReport {
            scoreButton(Copy.report, match: match, identifier: AccessibilityIdentifiers.matchReport)
        }
        if actions.canConfirm {
            actionButton(Copy.confirm, identifier: AccessibilityIdentifiers.matchConfirm) { await viewModel.confirm(match) }
                .lilyProminentButton()
        }
        if actions.canDispute {
            actionButton(Copy.dispute, identifier: AccessibilityIdentifiers.matchDispute) { await viewModel.dispute(match) }
                .lilyGlassButton()
        }
        if actions.offersWalkover {
            walkoverMenu(match, correcting: actions.canCorrect)
        }
        if actions.canSchedule {
            NavigationLink {
                MatchScheduleView(viewModel: viewModel, match: match) { dismiss() }
            } label: {
                Label(AppBranding.Tournaments.Schedule.title, systemImage: DesignTokens.Symbols.scheduled)
            }
            .lilyGlassButton(labelColor: .lilyInk)
            .disabled(viewModel.isBusy)
            .accessibilityIdentifier(AccessibilityIdentifiers.matchSchedule)
        }
    }

    /// Report or Record: enabled once both scores parse and the pair is allowed.
    private func scoreButton(_ title: String, match: TournamentMatch, identifier: String) -> some View {
        actionButton(title, identifier: identifier) {
            guard let parsed = scores.parsed else { return false }
            return await viewModel.report(match, scoreA: parsed.a, scoreB: parsed.b)
        }
        .lilyProminentButton()
        .disabled(!scores.canSubmit(permitsDraws: permitsDraws))
    }

    /// Correct result: enabled once both scores parse, the pair is allowed and it is not the score that stands.
    private func correctButton(_ match: TournamentMatch) -> some View {
        actionButton(Copy.correct, identifier: AccessibilityIdentifiers.matchCorrect) {
            guard let parsed = scores.parsed else { return false }
            return await viewModel.correct(match, .score(scoreA: parsed.a, scoreB: parsed.b))
        }
        .lilyProminentButton()
        .disabled(!scores.canSubmit(permitsDraws: permitsDraws) || scores.restates(match))
    }

    /// A write that closes the sheet when it went through; the detail behind already shows the answer.
    private func actionButton(_ title: String, identifier: String, _ write: @escaping () async -> Bool) -> some View {
        AsyncButton(title, write: write, onSuccess: { dismiss() })
            .accessibilityIdentifier(identifier)
    }

    /// The organiser picks who wins a match that was not played; in place of a result that stands, the side that
    /// holds a walkover already is not offered it again.
    private func walkoverMenu(_ match: TournamentMatch, correcting: Bool) -> some View {
        Menu {
            ForEach(MatchCorrection.walkoverSides(of: match), id: \.self) { entryID in
                Button(Copy.walkoverWinner(viewModel.entryName(entryID))) {
                    Task {
                        let done = correcting
                            ? await viewModel.correct(match, .walkover(winnerEntryID: entryID))
                            : await viewModel.walkover(match, winnerEntryID: entryID)
                        if done { dismiss() }
                    }
                }
                .accessibilityIdentifier(AccessibilityIdentifiers.matchWalkoverWinner(entryID))
            }
        } label: {
            Label(Copy.walkover, systemImage: DesignTokens.Symbols.walkover)
        }
        .menuStyle(.button)
        .lilyGlassButton(labelColor: .lilyInk)
        .disabled(viewModel.isBusy)
        .accessibilityIdentifier(AccessibilityIdentifiers.matchWalkover)
    }
}
