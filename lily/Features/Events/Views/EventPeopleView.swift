import SwiftUI

/// Opens the full "Who's in" list from the detail's People card. Carries the event itself, so any stack's registration
/// (`GroupDestinations`) builds the right list, however many details sit on it.
nonisolated struct EventPeopleDestination: Hashable {
    let event: SportEvent
}

/// Everyone in a game, split like the card that opens it: Hosting, then Going, each row opening the person's profile.
/// Fetches its own list on appear; the empty Going line shows only once a fetch answered.
struct EventPeopleView: View {
    /// `@State`, not a `let`: the registering stack's re-render re-runs the destination closure with a fresh model,
    /// which would replace the loaded list; the first one survives.
    @State private var viewModel: EventPeopleViewModel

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
            ForEach(people) { participant in
                ParticipantRow(participant: participant, isSelf: viewModel.isSelf(participant), deleted: deleted)
            }
        }
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        EventPeopleView(viewModel: dependencies.makeEventPeopleViewModel(for: MockEventFixtures.make(now: .now, count: 1)[0]))
    }
}
