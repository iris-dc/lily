import SwiftUI

/// Opens the full "Who's in" list from the detail's People card. Carries the event itself, so any stack's registration
/// (`GroupDestinations`) builds the right list, however many details sit on it.
nonisolated struct EventPeopleDestination: Hashable {
    let event: SportEvent
}

/// Everyone in a game, split like the card that opens it: Hosting, then Going, each row opening the person's profile.
/// Fetches its own list on appear; the empty Going line shows only once a fetch answered. The host's rows under
/// Going lift a menu with Remove on a long press, as a group's roster does for its admins; the question is asked
/// here, in a centered alert.
struct EventPeopleView: View {
    /// `@State`, not a `let`: the registering stack's re-render re-runs the destination closure with a fresh model,
    /// which would replace the loaded list; the first one survives.
    @State private var viewModel: EventPeopleViewModel
    /// The person the host is about to take out, while the question is up.
    @State private var removing: EventParticipant?
    @Environment(\.dismiss) private var dismiss

    private typealias Copy = AppBranding.People

    init(viewModel: EventPeopleViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ContentScreen {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                    // The host is known from the event, so their row stands from the first frame; the event's
                    // tombstone flag marks it: no link, the placeholder name. An event that names no host shows
                    // the section once the list did.
                    if !viewModel.hosting.isEmpty {
                        section(title: Copy.hostingRow, of: viewModel.hosting, deleted: viewModel.event.deleted)
                    }
                    goingSection
                        .arrivalFade(on: viewModel.hasLoaded)
                }
                .padding(DesignTokens.Layout.detailMargin)
                .readableColumn()
            }
        }
        .navigationTitle(AppBranding.Events.participantsTitle)
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
        .task { await viewModel.load() }
        .alert(item: $removing,
               title: { Copy.removeConfirmation(name: $0.displayName) },
               actions: { participant in
                   Button(AppBranding.remove, role: .destructive) {
                       Task { await viewModel.remove(participant) }
                   }
                   Button(AppBranding.Forms.cancel, role: .cancel) {}
               },
               message: { _ in Text(Copy.removeConfirmationMessage) })
        // Cancelled, or a private group's game the caller is out of: there is nobody left to list.
        .onChange(of: viewModel.isGone) {
            if viewModel.isGone { dismiss() }
        }
    }

    @ViewBuilder private var goingSection: some View {
        if viewModel.going.isEmpty {
            if viewModel.hasLoaded {
                DetailSection(title: Copy.goingRow) {
                    Text(Copy.nobodyGoingYet)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        } else {
            section(title: Copy.goingRow, of: viewModel.going)
        }
    }

    private func section(title: String, of people: [EventParticipant], deleted: Bool? = nil) -> some View {
        DetailSection(title: title) {
            ForEach(people) { row(for: $0, deleted: deleted) }
        }
    }

    /// A row the caller can do nothing to (everyone's but the host's view, the host's own row) gets no menu, so a
    /// long press lifts nothing.
    @ViewBuilder private func row(for participant: EventParticipant, deleted: Bool?) -> some View {
        let row = ParticipantRow(participant: participant, isSelf: viewModel.isSelf(participant), deleted: deleted)
        if viewModel.canRemove(participant) {
            row.contextMenu {
                Button(AppBranding.remove, role: .destructive) { removing = participant }
                    .accessibilityIdentifier(AccessibilityIdentifiers.participantRemove)
            }
        } else {
            row
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        EventPeopleView(viewModel: dependencies.makeEventPeopleViewModel(for: MockEventFixtures.make(now: .now, count: 1)[0]))
    }
}
#endif
