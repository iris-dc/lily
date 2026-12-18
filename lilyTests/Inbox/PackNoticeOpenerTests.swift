import Foundation
import SwiftUI
import Testing
@testable import lily

/// Where a notice about a pack of sessions leads: the pane the pack stands on for its reader, at the tab's root
/// with no page over it, read anew; a conversation's card leads there too and marks nothing stale; and what a
/// card says of its tap is the pane the tap lands on. The opener is the booking notices', which settles the
/// pane the same way for both (`BookingNoticeOpenerTests`).
@MainActor
struct PackNoticeOpenerTests {
    private let coach = SpyCoachProfileStore()
    private let changes = ChangeTracker()
    private let logger = SpyLogger()

    private func makeOpener(_ navigation: AppNavigation) -> any PackNoticeOpening {
        BookingNoticeOpener(coach: coach,
                            changes: changes,
                            places: ShellPlaceKeeper(over: navigation, logger: logger),
                            navigation: navigation,
                            logger: logger)
    }

    @Test func aPlayersNoticeLandsOnMySessionsAtTheRootAndMarksTheListsStale() async {
        let navigation = AppNavigation()
        navigation.coachesPath.append("something pushed")
        navigation.isProfilePresented = true

        await makeOpener(navigation).open(for: .booker, packID: "p1", from: "notice i1")

        #expect(navigation.selectedTab == .coaches && navigation.coachesSegment == .mySessions)
        #expect(navigation.coachesPath.isEmpty, "a pack has no page: what was pushed gives way to the pane")
        #expect(!navigation.isProfilePresented && navigation.coachesLanding == 1 && navigation.coachesStack == 1)
        #expect(changes.version == 1 && coach.loadIfStaleCount == 0 && coach.reloadCount == 0)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Pack p1 opened from notice i1") == 1)
    }

    /// A coach's notice lands on Coaching as a booking's does, with nothing over the pane.
    @Test func aCoachsNoticeLandsOnCoachingAtTheRoot() async {
        let navigation = AppNavigation()
        coach.coach = .fixture(id: TestFixtures.user.id)

        await makeOpener(navigation).open(for: .coach, packID: "p2", from: "a notification")

        #expect(coach.loadIfStaleCount == 1 && coach.reloadCount == 0)
        #expect(navigation.coachesSegment == .coaching && navigation.selectedTab == .coaches && changes.version == 1)
        #expect(navigation.coachesPath.isEmpty && navigation.coachesStack == 0)
    }

    /// What a card says of its tap is where the tap lands. A coach the store holds: Coaching. Someone a notice
    /// calls a coach who is none (the profile went, another account): My sessions, said and landed on. The
    /// person who asked and a side this build cannot name: My sessions, whoever the caller is.
    @Test func whatACardSaysOfItsTapIsWhereTheTapLands() async {
        let navigation = AppNavigation()
        let opener = makeOpener(navigation)

        #expect(opener.pane(for: .coach) == .mySessions && opener.openLabel(for: .coach).contains("sessions"))
        await opener.open(for: .coach, packID: "p4", from: "a conversation")
        #expect(navigation.coachesSegment == .mySessions && coach.reloadCount == 1, "asked again, and still no coach")
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "the caller is none") == 1)

        coach.coach = .fixture(id: TestFixtures.user.id)
        #expect(opener.pane(for: .coach) == .coaching && opener.openLabel(for: .coach).contains("coaching"))
        await opener.open(for: .coach, packID: "p4", from: "a conversation")
        #expect(navigation.coachesSegment == .coaching)

        for role in [BookingRole.booker, .unknown("operator")] {
            #expect(opener.pane(for: role) == .mySessions && opener.openLabel(for: role).contains("sessions"))
            await opener.open(for: role, packID: "p5", from: "a notification")
            #expect(navigation.coachesSegment == .mySessions, "\(role.wireName)")
        }
        #expect(coach.reloadCount == 1, "only a coach's notice asks who the caller is")
        #expect(opener.openLabel(for: .coach) != opener.openLabel(for: .booker))
    }

    /// The store holds "no coach" and the notice says otherwise (the caller became a coach on another device):
    /// the landing asks again and lands on Coaching, and what the card says follows the store.
    @Test func aCoachTheStoreLearnsOfAtTheTapLandsOnCoachingAndTheLabelFollows() async {
        let navigation = AppNavigation()
        let opener = makeOpener(navigation)
        coach.hasLoaded = true
        coach.reloaded = .fixture(id: TestFixtures.user.id)
        #expect(opener.pane(for: .coach) == .mySessions)

        await opener.open(for: .coach, packID: "p3", from: "a notification")

        #expect(coach.reloadCount == 1 && coach.loadIfStaleCount == 0 && navigation.coachesSegment == .coaching)
        #expect(opener.pane(for: .coach) == .coaching)
    }

    /// A pack's card in a conversation is no news: its tap lands on the pane of the reader's side as a notice
    /// does, the pack's coach on Coaching, and marks nothing stale, however often it is tapped.
    @Test func aConversationsCardLandsOnThePaneAndMarksNothingStale() async {
        let navigation = AppNavigation()
        let caller = TestFixtures.user.id
        coach.coach = .fixture(id: caller)
        navigation.coachesPath.append("something pushed")
        let pack = PackRef(packId: "p1", coachId: caller, offerName: "Lesson", sessions: 5, event: .approved)

        await makeOpener(navigation).openCard(of: pack, readBy: caller)
        #expect(navigation.selectedTab == .coaches && navigation.coachesSegment == .coaching && navigation.coachesPath.isEmpty)
        #expect(changes.version == 0 && coach.loadIfStaleCount == 1, "nothing of coaches is marked stale")

        await makeOpener(navigation).openCard(of: pack, readBy: caller)
        #expect(navigation.coachesLanding == 2 && navigation.coachesStack == 1 && changes.version == 0)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Pack p1 opened from a conversation") == 2)

        await makeOpener(navigation).openCard(of: pack, readBy: "sub-2")
        #expect(navigation.coachesSegment == .mySessions && changes.version == 0, "the person who asked reads it on their side")
    }

    /// The card's tap goes out as no news of the pack, on the side of whoever reads the conversation.
    @Test func theCardsTapIsNoNewsOfItsPack() async {
        let spy = SpyPackNoticeOpener()
        let pack = PackRef(packId: "p1", coachId: "sub-9", event: .closed, closedBy: .coach)

        await spy.openCard(of: pack, readBy: "sub-9")
        await spy.openCard(of: pack, readBy: "sub-2")
        await spy.openCard(of: pack, readBy: nil)

        #expect(spy.opened.map { $0.role } == [.coach, .booker, .booker])
        #expect(spy.opened.allSatisfy { !$0.tellingTheLists && $0.packID == "p1" && $0.source == "a conversation" })
    }

    /// In a build without the Coaches tab a notice opens nothing and marks nothing: no way to one can select a
    /// tab that is not drawn.
    @Test func withoutTheCoachesTabANoticeOpensNothing() async {
        let navigation = AppNavigation(tabs: AppTab.shown(coaches: false, chat: true))
        let tab = navigation.selectedTab

        await makeOpener(navigation).open(for: .booker, packID: "p6", from: "notice i2")

        #expect(navigation.selectedTab == tab && navigation.coachesLanding == 0 && changes.version == 0)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "coaches are switched off") == 1)
    }
}
