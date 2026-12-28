import SwiftUI

/// Every field of the host's own game, grouped the way a host thinks: the game, where, how many, and optional
/// details. Under each group the first thing still wrong with it, so a disabled Save button is never a mystery. A
/// new game is made in the creation wizard, whose pages draw the same fields.
/// Section contents are standalone views the sections recompose (`HostingGroupRow`, `EventPlayersFields`,
/// `EventDetailsFields`, and the Where parts in `+Place`); headers and first-issue footers stay here.
struct EventDraftForm<Model: EventDraftEditing>: View {
    @Bindable var viewModel: Model
    @FocusState var focusedField: Field?
    /// Places offered for what is typed into the name field, filled by `PlaceNameField`'s debounced machinery and
    /// drawn by the Where section's rows; owned here because the field and the rows are separate rows of one section.
    @State var suggestions: [PlaceSuggestion] = []

    enum Field { case title, locationName }

    private typealias Copy = AppBranding.Events.Create

    var body: some View {
        Form {
            gameSection
            whereSection
            playersSection
            detailsSection
        }
        .scrollContentBackground(.hidden)
        .readableColumn()
        .tint(Color.lilyAccent)
        // The row's own clear sits on a row a Form culls off-viewport; this belt on the never-removed Form guarantees
        // leaving the field always empties the rows, mounted or not, and is idempotent with the row-level clear.
        .onChange(of: focusedField) {
            if focusedField != .locationName { suggestions = [] }
        }
    }

    private var gameSection: some View {
        Section {
            TextField(Copy.titleField, text: $viewModel.draft.title, prompt: Text(Copy.titlePlaceholder))
                .textInputAutocapitalization(.sentences)
                .focused($focusedField, equals: .title)
                .submitLabel(.next)
                .onSubmit { focusedField = .locationName }
                .accessibilityIdentifier(AccessibilityIdentifiers.createTitle)
            typeChips
            if let fixedStart = viewModel.fixedStart {
                LabeledContent(Copy.startsAt, value: fixedStart.formatted(LilyTheme.DateStyles.dateTime))
                    .accessibilityIdentifier(AccessibilityIdentifiers.createFixedStart)
            } else {
                DatePicker(Copy.startsAt,
                           selection: $viewModel.draft.startsAt,
                           in: (viewModel.earliestStart...viewModel.latestTime).holding(viewModel.draft.startsAt))
            }
            EventFinishTimeControl(viewModel: viewModel)
            // The group a game is hosted in cannot change: shown read-only, or not at all for a game of its own.
            if viewModel.lockedGroup != nil {
                HostingGroupRow(lockedGroup: viewModel.lockedGroup,
                                showsNoEligibleGroups: false,
                                eligibleGroups: viewModel.eligibleGroups,
                                selection: $viewModel.draft.group)
            }
        } header: {
            Text(Copy.gameSection)
        } footer: {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                viewModel.issue(for: .titleMissing,
                                .titleTooLong,
                                .startsAtTooSoon,
                                .endsBeforeStart,
                                .endsTooFarBack,
                                .tooFarAhead)
                    .map { Text(Copy.message(for: $0)) }
                if viewModel.fixedStart != nil {
                    Text(Copy.startIsFixed)
                }
            }
        }
    }

    /// Single choice in the compact picker: a search, the head of the type list and "See all"; one type is always
    /// selected, and the current choice is never hidden. The picker draws its own caption: unfolded it is two rows of
    /// this section, which a wrapping stack would fuse back into one resizing row.
    private var typeChips: some View {
        EventTypeCompactPicker(caption: Copy.eventType, selected: viewModel.draft.type) { viewModel.draft.type = $0 }
    }

    private var playersSection: some View {
        Section {
            EventPlayersFields(viewModel: viewModel)
        } header: {
            Text(Copy.playersSection)
        } footer: {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                if let hint = Copy.hint(for: viewModel.draft.playerLimit) {
                    Text(hint)
                }
                viewModel.issue(for: .capacityOutOfRange, .capacityBelowParticipants).map { Text(Copy.message(for: $0)) }
            }
        }
    }

    private var detailsSection: some View {
        Section {
            EventDetailsFields(viewModel: viewModel)
        } header: {
            Text(Copy.detailsSection)
        } footer: {
            viewModel.issue(for: .descriptionTooLong, .lookingForTooLong, .priceUnreadable, .priceOutOfRange)
                .map { Text(Copy.message(for: $0)) }
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        ContentScreen {
            EventDraftForm(viewModel: dependencies.makeCreateEventViewModel { _ in })
        }
    }
}
#endif
