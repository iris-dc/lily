import Testing
@testable import lily

/// The unit tests run inside the app. As their host it stands empty: no composition root, so no session is
/// restored, no list is loaded and no request leaves the process beside the suites. The switch is compiled into
/// debug builds alone, which these tests are; that a release build has none is the compiler's to hold
/// (`AppConfig+TestHost.swift` marks the name unavailable there, and `ci.sh release-build` compiles it).
@MainActor
struct LilyAppHostTests {
    /// The app as this process started it: XCTest's mark is in the environment, so the app built no root.
    @Test func theTestHostBuildsNoCompositionRoot() {
        #expect(AppConfig.TestHost.isHosting(), "XCTest marks the process it loads the tests into")
        #expect(LilyApp().dependencies == nil)
    }

    /// The mark alone decides, whatever it holds; a process without it is the app, as a UI test launches it.
    @Test func aProcessHostsTheTestsOnlyUnderXCTestsMark() {
        let key = AppConfig.TestHost.environmentKey

        #expect(AppConfig.TestHost.isHosting(environment: [key: "/tmp/run.xctestconfiguration"]))
        #expect(AppConfig.TestHost.isHosting(environment: [key: ""]))
        #expect(!AppConfig.TestHost.isHosting(environment: ["XCODE_SCHEME_NAME": "lily"]))
        #expect(!AppConfig.TestHost.isHosting(environment: [:]))
    }
}
