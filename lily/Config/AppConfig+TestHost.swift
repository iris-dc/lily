import Foundation

#if DEBUG
nonisolated extension AppConfig {
    /// The app as the unit tests' host: the process XCTest loads the test bundle into. It draws nothing and builds no
    /// composition root, so the suites run beside no session restore, no list load and no request of the app's own.
    /// Debug builds only, like every switch that reaches the app from outside (`LaunchArguments.isHonored`): the
    /// unit tests host a debug build, and a release build that named this would not compile.
    enum TestHost {
        /// XCTest sets it in the process it injects a test bundle into and in no other: an app a UI test launches
        /// runs without it.
        static let environmentKey = "XCTestConfigurationFilePath"

        static func isHosting(environment: [String: String] = ProcessInfo.processInfo.environment) -> Bool {
            environment[environmentKey] != nil
        }
    }
}
#else
nonisolated extension AppConfig {
    /// A release build has no test host. The name is taken here so that it stays that way: naming it outside
    /// `#if DEBUG` is refused by the compiler, and so is a `TestHost` declared for every configuration.
    @available(*, unavailable, message: "The test host exists in debug builds only")
    enum TestHost {}
}
#endif
