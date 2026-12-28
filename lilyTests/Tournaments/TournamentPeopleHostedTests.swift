import SwiftUI
import Testing
import UIKit
@testable import lily

/// The entries list pushed over a tournament's detail, on a phone's screen in a stack of its own. The detail's
/// reading task is cancelled while the list covers it, so the list is the one that hears a change made elsewhere
/// (a team filled, an entry removed, the tournament started): one read per change, counted in the app's own log.
@MainActor
struct TournamentPeopleHostedTests {
    private struct Screen: View {
        let viewModel: TournamentDetailViewModel
        let phase: CoachesRootHost.Phase

        var body: some View {
            NavigationStack {
                TournamentPeopleView(viewModel: viewModel)
            }
            .environment(\.scenePhase, phase.value)
        }
    }

    private let logger = SpyLogger()
    private let phase = CoachesRootHost.Phase()

    private var rereads: Int {
        logger.count(in: .tournaments, at: .debug, mentioning: "is read again", "changed elsewhere")
    }

    /// Whether another read for a change came within a second of now.
    private func rereadsMore(than count: Int) async -> Bool {
        let deadline = ContinuousClock.now + .seconds(1)
        while rereads <= count && ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(20))
        }
        return rereads > count
    }

    @Test func theListReadsAgainWhenATournamentChangedElsewhere() async throws {
        let dependencies = await makeSignedInMockDependencies(logger: logger)
        let destination = TournamentDestination(id: MockTournamentFixtures.kickersCupID, name: "Kickers Cup")
        let viewModel = dependencies.makeTournamentDetailViewModel(for: destination) { _ in }
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: Screen(viewModel: viewModel, phase: phase))
        window.isHidden = false
        defer { window.isHidden = true }
        await settleOnScreen { viewModel.detail != nil }
        #expect(rereads == 0)

        dependencies.tournamentChanges.recordChange()
        await settleOnScreen { rereads == 1 }
        let readTwice = await rereadsMore(than: 1)
        #expect(rereads == 1 && !readTwice, "one read for the change")

        phase.value = .inactive
        dependencies.tournamentChanges.recordChange()
        let readWhileAway = await rereadsMore(than: 1)
        #expect(!readWhileAway, "nothing is read while the app is not in front")

        phase.value = .active
        await settleOnScreen { rereads == 2 }
        #expect(rereads == 2, "the change is read once the app is in front again")
    }
}
