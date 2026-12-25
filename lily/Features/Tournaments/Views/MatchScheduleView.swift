import SwiftUI

/// The organiser's time and place for one match, pushed from the match sheet: a date picker, a place name over the
/// tournament's venue (the spot stays the tournament's unless another is picked on the map; an empty name sends the
/// time alone) and Clear while the match has a schedule. Save closes the sheet once the write went through; the
/// detail behind already shows the match with its time. The rules are `MatchScheduleDraft`'s.
struct MatchScheduleView: View {
    let viewModel: TournamentDetailViewModel
    let match: TournamentMatch
    /// Closes the match sheet this screen is pushed in.
    let onDone: () -> Void
    @State private var draft: MatchScheduleDraft

    private typealias Copy = AppBranding.Tournaments.Schedule

    init(viewModel: TournamentDetailViewModel, match: TournamentMatch, onDone: @escaping () -> Void) {
        self.viewModel = viewModel
        self.match = match
        self.onDone = onDone
        let now = Date.now
        let proposal = viewModel.tournament.map { MatchSchedule.proposal(for: match, in: $0, now: now) } ?? MatchSchedule()
        _draft = State(initialValue: MatchScheduleDraft(proposal: proposal, stored: match.scheduledAt, now: now))
    }

    var body: some View {
        ContentScreen {
            Form {
                Section {
                    DatePicker(Copy.time, selection: $draft.scheduledAt, in: draft.earliest...draft.latest)
                        .accessibilityIdentifier(AccessibilityIdentifiers.matchScheduleTime)
                } header: {
                    Text(Copy.when)
                } footer: {
                    draft.timeIssue(now: .now).map { Text(Copy.message(for: $0)) }
                }
                Section {
                    PlaceFields(name: $draft.locationName,
                                coordinate: $draft.coordinate,
                                placeholder: Copy.placePlaceholder,
                                nameIdentifier: AccessibilityIdentifiers.matchLocationName,
                                pickerIdentifier: AccessibilityIdentifiers.matchPickOnMap)
                } header: {
                    Text(Copy.place)
                } footer: {
                    Text(Copy.placeFooter)
                }
                if match.hasSchedule {
                    Section {
                        Button(Copy.clear, role: .destructive) { Task { await send(MatchSchedule()) } }
                            .disabled(viewModel.isBusy)
                            .accessibilityIdentifier(AccessibilityIdentifiers.matchScheduleClear)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .readableColumn()
        }
        .navigationTitle(Copy.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                DraftSubmitButton(title: Copy.save, isEnabled: draft.isValid(now: .now)) {
                    await send(draft.schedule(venue: viewModel.tournament?.location.coordinate))
                }
                .accessibilityIdentifier(AccessibilityIdentifiers.matchScheduleSave)
            }
        }
    }

    private func send(_ schedule: MatchSchedule) async {
        if await viewModel.schedule(match, schedule) { onDone() }
    }
}
