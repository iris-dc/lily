import Testing
import UIKit
@testable import lily

/// The launch's animation freeze: off from the delegate's call, on again the turn after the root appeared.
/// Serialised: both tests flip `UIView`'s process-wide switch.
@MainActor
@Suite(.serialized)
struct LaunchAnimationsTests {
    @Test func animationsAreOffUntilTheTurnAfterTheResume() async {
        LaunchAnimations.freeze { _, _ in }
        #expect(!UIView.areAnimationsEnabled)

        LaunchAnimations.resumeAfterFirstFrame()
        #expect(!UIView.areAnimationsEnabled, "the frame being built commits first")

        await settle(until: { UIView.areAnimationsEnabled })
        #expect(UIView.areAnimationsEnabled)
    }

    /// Should the root never appear, the fallback's own block turns the animations on, after the delay it was
    /// given: nothing else resumes them here.
    @Test func theFallbackResumesWithoutTheRoot() {
        var scheduled: [(delay: TimeInterval, block: @MainActor () -> Void)] = []

        LaunchAnimations.freeze(resumingAfter: 0.05) { delay, block in scheduled.append((delay, block)) }
        #expect(!UIView.areAnimationsEnabled && scheduled.map(\.delay) == [0.05])

        scheduled.first?.block()
        #expect(UIView.areAnimationsEnabled)
    }
}
