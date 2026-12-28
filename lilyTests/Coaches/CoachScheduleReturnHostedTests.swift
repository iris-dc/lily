import SwiftUI
import Testing
import UIKit
@testable import lily

/// "Pick a time" across the app's leaving and coming back, on a phone's screen, in the Coaches stack as the tab
/// builds it. A start somebody else took, or one whose time came, while the app was in the background reaches
/// the page by no notice, so the page reads its starts once the app is back, and not when the scene was only
/// inactive for a moment (Control Centre, a system alert). The reads are counted in the app's own log.
@MainActor
struct CoachScheduleReturnHostedTests {
    private let logger = SpyLogger()

    private var reads: Int {
        logger.count(in: .coaches, at: .info, mentioning: "Loaded", "starts of coach \(MockCoachFixtures.martaID)")
    }

    /// Whether another read came within a second of now.
    private func readsMore(than count: Int, on host: CoachesRootHost) async -> Bool {
        await host.comes(within: .seconds(1)) { reads > count }
    }

    @Test func thePageReadsItsStartsAgainWhenTheAppComesBackFromTheBackground() async throws {
        let host = try await CoachesRootHost(showing: .coaching, logger: logger)
        defer { host.close() }
        let marta = try #require(MockCoachFixtures.coaches(now: .now, callerIsCoach: true)[MockCoachFixtures.martaID])
        host.navigation.pushOnCoaches(CoachScheduleDestination(coach: marta))
        await settleOnScreen { reads >= 1 }
        _ = await readsMore(than: reads, on: host)
        let opened = reads

        await host.move(through: .inactive, .active)
        let readOnAFlicker = await readsMore(than: opened, on: host)
        #expect(!readOnAFlicker && host.dependencies.stays.current == 0, "a scene that was only inactive was never away")

        await host.move(through: .inactive, .background)
        let readWhileAway = await readsMore(than: opened, on: host)
        #expect(!readWhileAway && host.dependencies.stays.current == 1, "nothing is read while the app is away")

        await host.move(through: .inactive, .active)
        await settleOnScreen { reads > opened }
        _ = await readsMore(than: reads, on: host)
        let returned = reads

        await host.move(through: .inactive, .active)
        let readAgain = await readsMore(than: returned, on: host)
        #expect(!readAgain, "what the return made stale is read once")
    }
}
