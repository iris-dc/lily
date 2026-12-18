import SwiftUI
import Testing
import UIKit
@testable import lily

/// What the Coaching pane presents (the invitation's sheet, the questions before a decline) on the Coaches root,
/// on a phone's screen. The root keeps the pane's models across a change of pane, and a sheet's item outlives
/// the presenter a landing takes away: the invitation must go with the pane, or it presents itself again,
/// unasked, when the pane comes back, and over a page landed on the pane. A question's item goes with its
/// alert, which the system takes down with the pane.
@MainActor
struct CoachingPaneQuestionsHostedTests {
    /// The Coaching pane on screen with Piotr's request to answer and the pack he asks for.
    private func showCoaching() async throws -> (host: CoachesRootHost, piotr: Booking) {
        let host = try await CoachesRootHost(showing: .coaching)
        await settleOnScreen { host.coaching.hasLoaded }
        await settleOnScreen { host.packs.hasAnswered }
        let piotr = try #require(host.coaching.agenda.requests.first { $0.id == MockCoachFixtures.piotrRequestID })
        return (host, piotr)
    }

    /// A coach's link lands on Find with that coach's page over it while the invitation is up; then the caller
    /// goes back and picks Coaching again.
    @Test func theInvitationDoesNotComeBackAfterALandingTookThePane() async throws {
        let (host, piotr) = try await showCoaching()
        defer { host.close() }
        await host.coaching.askToApprove(piotr)
        #expect(host.coaching.inviting == piotr, "the premise: Approve raises the invitation")
        await settleOnScreen { host.presented != nil }

        host.navigation.showCoaches(.find, pushing: CoachDestination(id: MockCoachFixtures.martaID))
        await settleOnScreen { host.presented == nil }
        #expect(host.coaching.inviting == nil, "what waited on the pane went with it")

        host.navigation.popCoachesToRoot()
        host.navigation.coachesSegment = .coaching
        let cameBack = await host.comes { host.presented != nil }
        #expect(!cameBack, "the invitation presented itself again, unasked")
        #expect(host.coaching.agenda.requests.contains { $0.id == piotr.id }, "the request still waits")
    }

    /// A notice about another session lands on Coaching itself, with that session's page over it: the root is
    /// shown anew, and the invitation that was up does not stand over the page.
    @Test func theInvitationDoesNotStandOverAPageLandedOnItsOwnPane() async throws {
        let (host, piotr) = try await showCoaching()
        defer { host.close() }
        await host.coaching.askToApprove(piotr)
        await settleOnScreen { host.presented != nil }

        let session = SessionDestination(bookingID: MockCoachFixtures.miaSessionID, role: .coach)
        host.navigation.showCoaches(.coaching, pushing: session)
        let wentDown = await host.comes { host.presented == nil }
        let cameBack = await host.comes { host.presented != nil }

        #expect(host.coaching.inviting == nil, "a landing shows the root anew, without what the pane presented")
        #expect(wentDown && !cameBack && host.navigation.coachesPath.count == 1, "the page stands with nothing over it")
    }

    /// The questions are alerts: the system takes one down with the pane and its item goes with it, so none
    /// comes back. Pinned here because the sheet beside them behaves otherwise.
    @Test func aQuestionGoesWithThePaneAndDoesNotComeBack() async throws {
        let (host, piotr) = try await showCoaching()
        defer { host.close() }
        let pack = try #require(host.packs.layout.requests.first?.pack)
        let asks: [(name: String, ask: () -> Void)] = [
            ("a request's decline", { host.coaching.askToDecline(piotr) }),
            ("a pack's decline", { host.packs.askToDecline(pack) })
        ]

        for (name, ask) in asks {
            ask()
            await settleOnScreen { host.presented is UIAlertController }

            host.navigation.coachesSegment = .mySessions
            await settleOnScreen { host.presented == nil }
            host.navigation.coachesSegment = .coaching

            let cameBack = await host.comes { host.presented != nil }
            #expect(!cameBack && host.coaching.declining == nil && host.packs.declining == nil, "\(name) came back, unasked")
        }
    }
}
