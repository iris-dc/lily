import SwiftUI
import Testing
import UIKit
@testable import lily

/// The root view is what counts the app's stays (`AppStays`): every screen that holds a copy against the stay
/// it was read in depends on that one line. The whole root on a phone's screen, on the mock world, under a
/// scene phase the test moves: reaching the background counts a stay; a scene that is only inactive for a
/// moment (Control Centre, a system alert) counts none.
@MainActor
struct AppRootStaysHostedTests {
    private struct Root: View {
        let dependencies: AppDependencies
        let phase: CoachesRootHost.Phase

        var body: some View {
            AppRootView(dependencies: dependencies)
                .environment(\.scenePhase, phase.value)
        }
    }

    @Test func theRootCountsAStayWhenTheSceneReachesTheBackgroundAndNoneWhileItIsOnlyInactive() async throws {
        let dependencies = makeMockDependencies(extraArguments: [AppConfig.LaunchArguments.freezeAurora])
        let phase = CoachesRootHost.Phase()
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: Root(dependencies: dependencies, phase: phase))
        window.isHidden = false
        window.layoutIfNeeded()
        defer { window.isHidden = true }
        let stays = dependencies.stays

        await move(phase, through: .inactive, .active)
        #expect(stays.current == 0, "a scene that was only inactive was never away")

        await move(phase, through: .inactive, .background)
        await settleOnScreen { stays.current == 1 }

        await move(phase, through: .inactive, .active, .inactive, .active)
        #expect(stays.current == 1, "coming back counts nothing, nor does a flicker after it")

        await move(phase, through: .inactive, .background)
        await settleOnScreen { stays.current == 2 }
    }

    /// The scene's phase moves one step at a time, each seen by the views, as the system moves it.
    private func move(_ phase: CoachesRootHost.Phase, through phases: ScenePhase...) async {
        for next in phases {
            phase.value = next
            for _ in 0..<3 { try? await Task.sleep(for: .milliseconds(20)) }
        }
    }
}
