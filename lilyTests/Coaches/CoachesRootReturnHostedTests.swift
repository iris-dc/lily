import SwiftUI
import Testing
import UIKit
@testable import lily

/// The Coaches root across the app's leaving and coming back, on a phone's screen. What reached the backend
/// while the app was away reaches the root by no notice, so the caller's loads run again at the return, and
/// the stores read what is stale by their own rules; while the app stays on the root, and while it is away,
/// nothing is read.
@MainActor
struct CoachesRootReturnHostedTests {
    @Test func theCallersLoadsRunAgainWhenTheAppComesBackToTheRoot() async throws {
        let host = try await CoachesRootHost(showing: .find)
        defer { host.close() }
        let myCoach = host.dependencies.myCoach
        // The title's count is the last thing the caller's task reads: once it stands, that run is over.
        await settleOnScreen { host.coaching.hasLoaded }
        let before = try #require(myCoach.coach)

        // The coach changes at the backend, as on the coach's other device, and nothing tells this one.
        var changed = CoachDraft(coach: before)
        changed.headline = "Back from the summer break"
        _ = try await host.dependencies.myCoachRepository.save(changed)
        myCoach.markStale()
        let readWhileOnScreen = await host.comes { myCoach.coach?.headline != before.headline }
        #expect(!readWhileOnScreen, "nothing reads while the app stays on the root with nothing of coaches changed")

        host.phase.value = .background
        let readWhileAway = await host.comes { myCoach.coach?.headline != before.headline }
        #expect(!readWhileAway, "nor while the app is away")

        host.phase.value = .active
        await settleOnScreen { myCoach.coach?.headline == changed.headline }
        #expect(host.navigation.coachesSegment == .find && host.presented == nil, "read behind the pane, with nothing raised")
    }
}
