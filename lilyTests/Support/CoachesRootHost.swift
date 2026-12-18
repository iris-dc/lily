import SwiftUI
import Testing
import UIKit
@testable import lily

/// The Coaches root of the mock coach on a phone's screen, in the stack the tab builds for it, with the root's
/// own pane models in hand: SwiftUI keeps the models of the root it installed first, and they stay while the
/// stack is not replaced. A window a test puts up is in no scene of the app's own, so the test says whether
/// the app is on screen (`phase`); the app's stays are counted under that phase as the root view counts them.
@MainActor
struct CoachesRootHost {
    @Observable
    final class Phase {
        var value = ScenePhase.active
    }

    /// The Coaches stack as `CoachesTab` builds it, over a root made where the host can take its models.
    private struct Tab: View {
        let dependencies: AppDependencies
        let phase: Phase
        let makeRoot: () -> CoachesView

        var body: some View {
            @Bindable var navigation = dependencies.navigation
            NavigationStack(path: $navigation.coachesPath) {
                makeRoot().coachDestinations(dependencies: dependencies)
            }
            .id(navigation.coachesStack)
            .countsStays(dependencies.stays)
            .environment(\.scenePhase, phase.value)
        }
    }

    let dependencies: AppDependencies
    let window: UIWindow
    let controller: UIViewController
    let coaching: CoachingDashboardViewModel
    let packs: CoachingPacksViewModel
    let phase = Phase()

    var navigation: AppNavigation { dependencies.navigation }
    /// What the root presents over itself right now: a sheet or a question of one of its panes.
    var presented: UIViewController? { controller.presentedViewController }

    /// Signs the mock coach in, lands on `pane` and puts the root on screen. A suite that counts what was
    /// read hands in the logger the app writes to.
    init(showing pane: CoachesSegment, logger: SpyLogger? = nil) async throws {
        let dependencies = await Self.makeDependencies(logger: logger)
        await dependencies.myCoach.loadIfStale()
        dependencies.navigation.showCoaches(pane)
        let door = dependencies.makeCoachDoor()
        let roots = Recorded<CoachesView>()
        let tab = Tab(dependencies: dependencies, phase: phase) {
            let root = CoachesView(dependencies: dependencies, door: door)
            roots.record(root)
            return root
        }
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        window = UIWindow(windowScene: scene)
        controller = UIHostingController(rootView: tab)
        window.rootViewController = controller
        window.isHidden = false
        window.layoutIfNeeded()
        let models = Mirror(reflecting: try #require(roots.values.first))
        coaching = try #require(models.descendant("_coaching") as? State<CoachingDashboardViewModel>).wrappedValue
        packs = try #require(models.descendant("_coachingPacks") as? State<CoachingPacksViewModel>).wrappedValue
        self.dependencies = dependencies
    }

    /// The mock world with its caller a coach and signed in: as the launch arguments build it, or, for a
    /// suite that reads the log, the same world writing to `logger`.
    private static func makeDependencies(logger: SpyLogger?) async -> AppDependencies {
        guard let logger else {
            return await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        }
        let defaults = makeTestDefaults()
        let store = UserDefaultsSessionStore(defaults: defaults, logger: logger)
        let identity = SessionIdentityProvider()
        let world = Repositories.mock(identity: identity, logger: logger, coaching: MockCoachOptions(callerIsCoach: true))
        let dependencies = AppDependencies(logger: logger,
                                           sessionStore: store,
                                           authService: MockAuthService(delay: .zero, store: store),
                                           identity: identity,
                                           eventRepository: world.events,
                                           profileRepository: world.profile,
                                           feedbackRepository: world.feedback,
                                           interactionRecorder: world.interactions,
                                           locationService: MockLocationService(),
                                           groupRepositories: world.groups,
                                           coachRepositories: world.coaches,
                                           pushRegistrar: world.pushRegistrar,
                                           deviceRepository: world.devices,
                                           defaults: defaults)
        await dependencies.sessionController.signIn(with: .apple)
        return dependencies
    }

    /// The scene's phase moves one step at a time, each seen by the views, as the system moves it.
    func move(through phases: ScenePhase...) async {
        for next in phases {
            phase.value = next
            for _ in 0..<3 { try? await Task.sleep(for: .milliseconds(20)) }
        }
    }

    /// Waits on the wall clock, as a presentation takes real time, and answers whether `condition` came to hold
    /// `within` that long.
    func comes(within limit: Duration = .seconds(3), _ condition: () -> Bool) async -> Bool {
        let deadline = ContinuousClock.now + limit
        while !condition() && ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(20))
        }
        return condition()
    }

    func close() {
        controller.dismiss(animated: false)
        window.isHidden = true
    }
}
