import SwiftUI

/// "Add player": one field for a hand-added teammate's name, judged by the team-name limits, and Add in the bar. For
/// a teammate who is not on iskra: they count toward the team's size, their row opens no profile and never takes the
/// captaincy. Closes as soon as the fresh detail lists them.
struct AddPlayerSheet: View {
    let viewModel: TournamentDetailViewModel
    /// The entry is read from the detail by id per frame: a team that vanished meanwhile (the organiser removed it,
    /// a refresh swept it) closes the sheet instead of presenting a blank one.
    let entryID: String
    let errorCenter: ErrorCenter
    @State private var name = ""
    /// The id of the player being added: kept while the name stands, so a second tap after a lost answer names
    /// the same player; another name is another player.
    @State private var clientMemberID = UUID().uuidString
    @FocusState private var isFocused: Bool
    @Environment(\.dismiss) private var dismiss

    private typealias Copy = AppBranding.Tournaments

    private var issue: TeamNameIssue? { TeamNameIssue.issue(in: name) }
    private var entry: TournamentEntry? { viewModel.detail?.entry(id: entryID) }

    var body: some View {
        NavigationStack {
            ContentScreen {
                Form {
                    Section {
                        TextField(Copy.playerNamePlaceholder, text: $name)
                            .textInputAutocapitalization(.words)
                            .focused($isFocused)
                            .submitLabel(.done)
                            .accessibilityIdentifier(AccessibilityIdentifiers.tournamentPlayerName)
                    } footer: {
                        if let issue, !name.isEmpty {
                            Text(Copy.playerNameMessage(for: issue))
                        } else {
                            Text(Copy.addPlayerNote)
                        }
                    }
                }
                .scrollContentBackground(.hidden)
                .readableColumn()
            }
            .navigationTitle(Copy.addPlayer)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(AppBranding.Forms.cancel, role: .cancel) { dismiss() }
                        .lilyToolbarTextButton()
                        .disabled(viewModel.isBusy)
                }
                ToolbarItem(placement: .confirmationAction) {
                    DraftSubmitButton(title: Copy.addPlayer, isEnabled: issue == nil && entry != nil) {
                        guard let entry else { return }
                        await viewModel.addPlayer(named: name, to: entry, clientMemberID: clientMemberID) { dismiss() }
                    }
                    .accessibilityIdentifier(AccessibilityIdentifiers.tournamentPlayerSubmit)
                }
            }
            .tint(Color.lilyAccent)
        }
        .presentationDetents([.medium])
        .lilyFormSheet(errorCenter: errorCenter, lockedWhile: viewModel.isBusy)
        .onAppear { isFocused = true }
        .onChange(of: name.trimmed) { clientMemberID = UUID().uuidString }
        .onChange(of: entry == nil, initial: true) { _, gone in
            if gone { dismiss() }
        }
    }
}
