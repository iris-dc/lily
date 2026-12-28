import SwiftUI
import Testing
import UIKit
@testable import lily

/// A tournament's detail across the app's leaving and coming back, on a phone's screen in a stack of its own.
/// Room events are not replayed, so what happened to the tournament while the app was in the background reaches
/// the screen by a read alone: one once the app is back, none while it is away or when the scene was only
/// inactive for a moment (Control Centre, a system alert). The reads are counted in the app's own log.
@MainActor
struct TournamentDetailReturnHostedTests {
    /// The detail as a tab pushes it, with the scene's phase in the test's hand: a window a test puts up is in
    /// no scene of the app's own. The app's stays are counted under that phase as the root view counts them.
    private struct Screen: View {
        let viewModel: TournamentDetailViewModel
        let dependencies: AppDependencies
        let phase: CoachesRootHost.Phase

        var body: some View {
            NavigationStack {
                TournamentDetailView(viewModel: viewModel, dependencies: dependencies)
            }
            .countsStays(dependencies.stays)
            .environment(\.scenePhase, phase.value)
        }
    }

    private let logger = SpyLogger()
    private let phase = CoachesRootHost.Phase()

    private var rereads: Int {
        logger.count(in: .tournaments, at: .debug, mentioning: "is read again", "last return")
    }

    /// The scene's phase moves one step at a time, each seen by the views, as the system moves it.
    private func move(through phases: ScenePhase...) async {
        for next in phases {
            phase.value = next
            for _ in 0..<3 { try? await Task.sleep(for: .milliseconds(20)) }
        }
    }

    /// Whether another read for a return came within a second of now.
    private func rereadsMore(than count: Int) async -> Bool {
        let deadline = ContinuousClock.now + .seconds(1)
        while rereads <= count && ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(20))
        }
        return rereads > count
    }

    @Test func theDetailReadsOnceWhenTheAppComesBackFromTheBackground() async throws {
        let dependencies = await makeSignedInMockDependencies(logger: logger)
        let destination = TournamentDestination(id: MockTournamentFixtures.kickersCupID, name: "Kickers Cup")
        let viewModel = dependencies.makeTournamentDetailViewModel(for: destination) { _ in }
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: Screen(viewModel: viewModel,
                                                                         dependencies: dependencies,
                                                                         phase: phase))
        window.isHidden = false
        defer { window.isHidden = true }
        await settleOnScreen { viewModel.detail != nil }

        await move(through: .inactive, .active)
        let readOnAFlicker = await rereadsMore(than: 0)
        #expect(!readOnAFlicker && dependencies.stays.current == 0, "a scene that was only inactive was never away")

        await move(through: .inactive, .background)
        let readWhileAway = await rereadsMore(than: 0)
        #expect(!readWhileAway && dependencies.stays.current == 1, "nothing is read while the app is away")

        await move(through: .inactive, .active)
        await settleOnScreen { rereads == 1 }
        let readAgain = await rereadsMore(than: 1)
        #expect(!readAgain, "one read for the return")
    }
}
