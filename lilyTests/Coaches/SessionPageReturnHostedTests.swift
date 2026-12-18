import SwiftUI
import Testing
import UIKit
@testable import lily

/// A session's page across the app's leaving and coming back, on a phone's screen, in the Coaches stack as the
/// tab builds it. What happened to the booking while the app was in the background reaches the page by no
/// notice, so the page reads it once the app is back: once, whether the page was on screen or under a chat
/// while the app was away, and not at all when the scene was only inactive for a moment (Control Centre, a
/// system alert). The reads are counted in the app's own log.
@MainActor
struct SessionPageReturnHostedTests {
    private let logger = SpyLogger()
    private let session = MockCoachFixtures.miaSessionID

    private var reads: Int {
        logger.count(in: .coaches, at: .info, mentioning: "Loaded booking \(session)")
    }

    /// The mock coach on the page of Mia's session, landed on over the Coaching pane and read once.
    private func showSession() async throws -> CoachesRootHost {
        let host = try await CoachesRootHost(showing: .coaching, logger: logger)
        await settleOnScreen { host.coaching.hasLoaded }
        host.navigation.pushOnCoaches(SessionDestination(bookingID: session, role: .coach))
        await settleOnScreen { reads == 1 }
        return host
    }

    /// Whether another read came within a second of now.
    private func readsMore(than count: Int, on host: CoachesRootHost) async -> Bool {
        await host.comes(within: .seconds(1)) { reads > count }
    }

    @Test func thePageReadsOnceWhenTheAppComesBackFromTheBackground() async throws {
        let host = try await showSession()
        defer { host.close() }
        let stays = host.dependencies.stays

        await host.move(through: .inactive, .active)
        let readOnAFlicker = await readsMore(than: 1, on: host)
        #expect(!readOnAFlicker && stays.current == 0, "a scene that was only inactive was never away")

        await host.move(through: .inactive, .background)
        let readWhileAway = await readsMore(than: 1, on: host)
        #expect(!readWhileAway && stays.current == 1, "nothing is read while the app is away")

        await host.move(through: .inactive, .active)
        await settleOnScreen { reads == 2 }
        let readAgain = await readsMore(than: 2, on: host)
        #expect(!readAgain, "one read for the return")
    }

    /// The common way out and back: Message, another app, back to the chat, Back to the session.
    @Test func aPageUnderAChatWhileTheAppWasAwayReadsOnceForThatReturn() async throws {
        let host = try await showSession()
        defer { host.close() }
        let mia = try #require(host.coaching.bookings.first { $0.id == session })
        let starter = host.dependencies.makeConversationStarter()
        let conversation = try #require(await starter.start(with: mia.bookerId))
        host.navigation.pushOnCoaches(ChatDestination(group: conversation))
        _ = await readsMore(than: 1, on: host)
        #expect(reads == 1 && host.navigation.coachesPath.count == 2, "the premise: the chat covers the page")

        // A page nobody looks at runs no task: whether it reads now or once it shows again is SwiftUI's.
        await host.move(through: .inactive, .background, .inactive, .active)
        _ = await readsMore(than: 1, on: host)

        host.navigation.coachesPath.removeLast()
        await settleOnScreen { reads == 2 }
        let readAgain = await readsMore(than: 2, on: host)
        #expect(!readAgain && host.dependencies.stays.current == 1, "one read for the return, by the time the page shows")
    }
}
