import SwiftUI

/// The Coaching pane's last tool chip: the coach's own page to pass on. A tap raises the share sheet with the
/// QR code, made by what the root handed down (`\.coachSharing`); where nothing was handed down the chip is
/// the system's share of the link alone (`ShareButton`), and for a coach whose page has no link it draws
/// nothing. The pane is no sheet, so the chip may present one.
struct CoachShareChip: View {
    let coach: Coach
    @Environment(\.coachSharing) private var sharing
    /// The sheet's model while the sheet is up: one per presentation.
    @State private var presented: CoachShareViewModel?

    var body: some View {
        if let link = CoachShareLink(coachID: coach.id).url, !coach.isDeleted {
            chip(sharing: link)
                .buttonStyle(.plain)
                .lilyHoverable()
                .accessibilityIdentifier(AccessibilityIdentifiers.coachingShare)
                .sheet(item: $presented) { CoachShareSheet(viewModel: $0) }
        }
    }

    @ViewBuilder
    private func chip(sharing link: URL) -> some View {
        if let sharing {
            Button {
                presented = sharing.makeViewModel(for: coach)
            } label: {
                label
            }
        } else {
            ShareButton(request: .coachPage(link, coachID: coach.id)) { label }
        }
    }

    private var label: some View {
        CoachingToolChipLabel(title: AppBranding.Coaches.Share.action, systemImage: DesignTokens.Symbols.share)
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: true)
    ContentScreen {
        if let coach = coaches[MockCoachFixtures.callerMarker] {
            CoachingToolChips { CoachShareChip(coach: coach) }
                .environment(\.coachSharing, dependencies.coachSharing)
        }
    }
}
