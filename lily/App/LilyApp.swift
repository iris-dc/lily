import SwiftUI

@main
struct LilyApp: App {
    @UIApplicationDelegateAdaptor(LilyAppDelegate.self) private var appDelegate
    /// `nil` in the unit tests' host (`AppConfig.TestHost`): a root built there would restore a session and load the
    /// tabs' lists over the network beside the suites, which build their own roots.
    let dependencies: AppDependencies? = LilyApp.makeDependencies()

    /// The composition root of this launch. The test host is asked for in debug builds alone: the unit tests host
    /// a debug build, and a release build has neither the question nor the branch. What an earlier launch left of
    /// attachments never sent goes first: no unsent message outlives a launch.
    private static func makeDependencies() -> AppDependencies? {
        #if DEBUG
        if AppConfig.TestHost.isHosting() { return nil }
        #endif
        let dependencies = AppDependencies.makeDefault()
        dependencies.unsentFiles.sweep(because: "launch")
        return dependencies
    }

    var body: some Scene {
        WindowGroup {
            if let dependencies {
                AppRootView(dependencies: dependencies)
                    .tint(Color.lilyAccent)
            } else {
                // The suites stand their own windows in this scene; UIKit's animations come back as after the
                // root's first frame.
                Color.clear.onAppear { LaunchAnimations.resumeAfterFirstFrame() }
            }
        }
        .commands {
            if let dependencies { ShellCommands(dependencies: dependencies) }
        }
    }
}
