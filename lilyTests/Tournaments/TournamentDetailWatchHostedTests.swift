import SwiftUI
import Testing
import UIKit
@testable import lily

/// A tournament's detail on screen keeps the tournament's room watched, and gives the watch back when it leaves.
@MainActor
struct TournamentDetailWatchHostedTests {
    @Test func theDetailWatchesItsRoomWhileItIsShown() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let destination = TournamentDestination(id: MockTournamentFixtures.kickersCupID, name: "Kickers Cup")
        let viewModel = dependencies.makeTournamentDetailViewModel(for: destination) { _ in }
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: NavigationStack {
            TournamentDetailView(viewModel: viewModel, dependencies: dependencies)
        })
        window.isHidden = false
        defer { window.isHidden = true }

        await settleOnScreen { dependencies.realtime.watchedRoomIDs.values.contains(MockTournamentFixtures.kickersCupID) }

        window.rootViewController = UIHostingController(rootView: Color.clear)
        await settleOnScreen { dependencies.realtime.watchedRoomIDs.isEmpty }
    }
}
