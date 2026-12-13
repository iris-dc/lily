import Foundation
import SwiftUI
import Testing
@testable import lily

/// What a conversation, the inbox and a notification tell of a pack of sessions, through the composition root on
/// the mock world: the inbox's notices and the panes they land on, what a live notice makes stale, the cards of a
/// conversation, a tapped notification, and what the coaches' collaborators are wired to.
@MainActor
struct AppDependenciesPackNoticeTests {
    /// A player's mock inbox tells of the pack Marta approved; a coach's also of the pack Piotr asks for. Each
    /// lands on the pane the pack stands on for the caller, at the tab's root, and is news of the pack.
    @Test func theMockInboxTellsOfThePacksAndTheirNoticesLandOnTheirPanes() async throws {
        let player = await makeSignedInMockDependencies()
        await player.makeInboxViewModel().appear()
        let own = player.inbox.items.filter { $0.pack != nil }
        #expect(own.map { $0.id } == [MockInboxFixtures.packApprovedID] && own.first?.kind == .packApproved)

        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        let navigation = dependencies.navigation
        let inbox = dependencies.makeInboxViewModel()
        await inbox.appear()
        let notices = dependencies.inbox.items.filter { $0.pack != nil }
        try #require(notices.map { $0.id } == [MockInboxFixtures.packApprovedID, MockInboxFixtures.packRequestedID])
        let (approved, requested) = (notices[0], notices[1])
        #expect(approved.kind == .packApproved && approved.pack?.packId == MockCoachFixtures.callerActivePackID)
        #expect(approved.pack?.recipientRole == .booker && approved.pack?.sessions == 5)
        let confirmedLine = try #require(approved.caption)
        #expect(confirmedLine.contains("Marta Kowalska") && confirmedLine.contains("Private lesson"))
        #expect(requested.kind == .packRequested && requested.pack?.packId == MockCoachFixtures.piotrPackRequestID)
        let askedLine = try #require(requested.caption)
        #expect(requested.pack?.recipientRole == .coach && askedLine.contains("Piotr") && askedLine.contains("Lesson"))
        let stamps = dependencies.inbox.items.map(\.createdAt)
        #expect(stamps == stamps.sorted(), "ids follow time, so each day has one chip")
        #expect(dependencies.inbox.items.last?.id == MockInboxFixtures.eventInviteID, "the newest stays the event invite")

        let version = dependencies.coachChanges.version
        navigation.pushOnCoaches(CoachDestination(id: MockCoachFixtures.martaID))
        await inbox.openPack(for: requested)
        #expect(navigation.selectedTab == .coaches && navigation.coachesSegment == .coaching && navigation.coachesPath.isEmpty)
        let afterTheRequest = dependencies.coachChanges.version
        #expect(afterTheRequest > version && dependencies.myCoach.isCoach, "a notice is news of its pack")
        let asked = try #require(requested.pack)
        let confirmed = try #require(approved.pack)
        #expect(inbox.pane(for: asked) == .coaching && inbox.pane(for: confirmed) == .mySessions)
        #expect(inbox.openLabel(for: asked).contains("coaching") && inbox.openLabel(for: confirmed).contains("sessions"))

        await inbox.openPack(for: approved)
        #expect(navigation.coachesSegment == .mySessions && navigation.coachesPath.isEmpty)
        #expect(dependencies.coachChanges.version > afterTheRequest && dependencies.errorCenter.current == nil)
    }

    /// A pack's notice that arrives live makes everything of coaches stale, the packs with it.
    @Test func aLivePackNoticeMarksTheCoachesListsStale() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let version = dependencies.coachChanges.version
        let notice = try ContractSamples.decode(InboxItem.self, from: ContractSamples.inboxPackApproved)

        dependencies.inbox.apply(notice)
        #expect(dependencies.coachChanges.version == version + 1)
    }

    /// The conversation with a coach the caller holds a pack with carries the request and the approval as
    /// rows; a tapped card's route and a tapped notification's land on the caller's pane, the card marking
    /// nothing stale.
    @Test func aConversationCarriesThePacksRowsAndATappedNotificationOpensItsPane() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let caller = try #require(dependencies.identity.currentUserID)
        let conversation = try #require(await dependencies.makeConversationStarter().start(with: MockCoachFixtures.martaID))
        let thread = try await dependencies.chatRepository.newest(groupID: conversation.id).items
        let rows = thread.filter { $0.pack != nil }
        try #require(rows.compactMap { $0.pack?.event } == [.requested, .approved])
        #expect(rows[0].senderUserId == caller && rows[1].senderUserId == MockCoachFixtures.martaID)
        let pack = try #require(rows[1].pack)
        #expect(pack.packId == MockCoachFixtures.callerActivePackID && pack.side(of: caller) == .booker)
        let shown = ChatTimeline.rows(ChatTimeline.Input(messages: thread, currentUserID: caller, showsBookings: true))
        #expect(shown.contains(.system(rows[1])), "the approval is a row of the transcript")

        let version = dependencies.coachChanges.version
        #expect(dependencies.packNotices.pane(for: pack.side(of: caller)) == .mySessions)
        await dependencies.packNotices.openCard(of: pack, readBy: caller)
        #expect(dependencies.navigation.selectedTab == .coaches && dependencies.navigation.coachesSegment == .mySessions)
        #expect(dependencies.coachChanges.version == version, "a card is no news")

        dependencies.navigation.selectedTab = .home
        dependencies.pushCoordinator.handleTap(.pack(id: pack.packId, role: .booker))
        await dependencies.pushCoordinator.openPendingTap()
        #expect(dependencies.navigation.selectedTab == .coaches && dependencies.navigation.coachesSegment == .mySessions)
        #expect(dependencies.coachChanges.version == version + 1, "a notification is")
    }

    /// One opener settles the pane for a booking's notice and a pack's, and the realtime controller counts on
    /// the coaches' own counter, so a pack's row that arrives for a conversation that is not open reaches the
    /// lists the panes read.
    @Test func theOpenerAndTheCounterAreTheCoachesOwn() async {
        let dependencies = await makeSignedInMockDependencies()

        #expect(dependencies.packNotices as AnyObject === dependencies.bookingNotices as AnyObject)
        #expect(dependencies.groups.realtime.coachChanges === dependencies.coachChanges)
    }

    /// The mock inbox tells of the packs the coaches world holds, not of the fixtures over again: a world
    /// that holds none tells of none, and a pack as the world stores it is the one its notice names.
    @Test func theMockInboxReadsItsPacksOffTheWorld() throws {
        let world = MockCoachWorld(callerIsCoach: true).mock
        let now = world.now()
        let none = MockInboxFixtures.bookingNotices(coaches: world.storedCoaches,
                                                    bookings: world.storedBookings,
                                                    packs: [:],
                                                    now: now)
        #expect(!none.isEmpty && none.allSatisfy { $0.pack == nil }, "the bookings' notices alone")

        let stored = try #require(world.storedPacks[MockCoachFixtures.callerActivePackID])
        let onlyTheCallers = MockInboxFixtures.bookingNotices(coaches: world.storedCoaches,
                                                              bookings: world.storedBookings,
                                                              packs: [stored.id: stored],
                                                              now: now)
        let told = onlyTheCallers.compactMap { $0.pack }
        #expect(told.map { $0.packId } == [stored.id] && told.first?.sessions == stored.sessions)
        #expect(onlyTheCallers.count == none.count + 1, "Piotr's request is not in this world, so it is not told")
    }
}
