import Foundation
import Testing
@testable import lily

/// An invite card's menu: who it is offered about, what a block takes off the inbox and what a refused one keeps.
@MainActor
struct InboxViewModelModerationTests {
    private let harness = GroupHarness()
    private let moderation = FakeModerationRepository()
    private let noor = InviteSender(id: "u-noor", name: "Noor")
    private let invite = InboxItem.invite(id: "i2")
    private let tournamentInvite = InboxItem.tournamentInvite(id: "i3")
    private let othersInvite = InboxItem.eventInvite(id: "i4", inviterName: "Sam")
    private let reminder = InboxItem.reminder(id: "i1", eventID: "e")

    private func makeBlocks() -> BlockListStore {
        BlockListStore(repository: moderation, identity: harness.identity, logger: harness.logger)
    }

    /// The harness's inbox screen with the block list and the report sheet wired, already appeared over `items`.
    private func openInbox(_ items: [InboxItem], blocks: BlockListStore) async -> InboxViewModel {
        harness.inboxRepository.pages = [.fixture(items)]
        harness.inboxRepository.items = items
        let harness = harness
        let moderation = moderation
        let opener = EventOpener(events: harness.events,
                                 navigation: harness.navigation,
                                 places: harness.places,
                                 errorCenter: harness.errorCenter,
                                 logger: harness.logger)
        let viewModel = InboxViewModel(store: harness.inbox,
                                       repository: harness.inboxRepository,
                                       opener: opener,
                                       myGroups: harness.store,
                                       groupRepository: harness.repository,
                                       tournamentChanges: harness.tournamentChanges,
                                       eventChanges: harness.eventChanges,
                                       bookingNotices: harness.bookingNotices,
                                       packNotices: harness.packNotices,
                                       identity: harness.identity,
                                       places: harness.places,
                                       navigation: harness.navigation,
                                       errorCenter: harness.errorCenter,
                                       logger: harness.logger,
                                       blocks: blocks,
                                       makeReport: { target in
                                           ReportViewModel(target: target,
                                                           title: "Report person",
                                                           repository: moderation,
                                                           errorCenter: harness.errorCenter,
                                                           logger: harness.logger)
                                       },
                                       tryAgainDelay: .zero)
        await viewModel.appear()
        return viewModel
    }

    @Test func theMenuIsOfferedAboutSomebodyElseToASignedInCaller() async {
        let viewModel = await openInbox([invite], blocks: makeBlocks())
        let myself = InviteSender(id: TestFixtures.user.id, name: "Me")

        #expect(viewModel.canModerate(noor) && viewModel.canBlock(noor))
        #expect(!viewModel.canModerate(myself) && !viewModel.canBlock(myself), "nobody reports or blocks themselves")

        harness.identity.currentUserID = nil
        #expect(!viewModel.canModerate(noor) && !viewModel.canBlock(noor), "a guest has no block list")
    }

    @Test func aScreenWithoutTheBlockListOffersNoMenu() async {
        let viewModel = await harness.openInbox([invite])

        #expect(!viewModel.canModerate(noor) && !viewModel.canBlock(noor))
        await viewModel.block(noor)
        #expect(harness.inbox.items == [invite] && harness.presentedError == nil)
    }

    @Test func askingRaisesTheSheetForThePersonAndTheAlertForTheSender() async {
        let viewModel = await openInbox([invite], blocks: makeBlocks())

        viewModel.askToReport(noor)
        viewModel.askToBlock(noor)

        #expect(viewModel.reporting == .user("u-noor") && viewModel.blocking == noor)
        let report = viewModel.reportViewModel(for: .user("u-noor"))
        #expect(report?.target == .user("u-noor"))
        #expect(moderation.blockedUserIDs.isEmpty, "asking blocks nobody: the alert's button does")
    }

    @Test func blockingAnInviterDropsTheirCards() async {
        let blocks = makeBlocks()
        let viewModel = await openInbox([reminder, invite, tournamentInvite, othersInvite], blocks: blocks)
        harness.inboxRepository.pages = [.fixture([reminder, othersInvite])]

        await viewModel.block(noor)

        #expect(moderation.blockedUserIDs == ["u-noor"] && blocks.blockedUserIDs == ["u-noor"])
        #expect(harness.inbox.items.map(\.id) == ["i1", "i4"], "Noor's two invites are gone, the rest stands")
        #expect(harness.inboxRepository.pageRequests.count == 2, "the inbox was read again")
        #expect(!viewModel.canBlock(noor) && viewModel.canModerate(noor), "blocked once; a report is still offered")
        #expect(harness.inboxLogs(.info).mentioning("Blocked invite sender", "u-noor").count == 1)
        #expect(harness.inboxLogs(.info).mentioning("Dropped 2 items").count == 1 && harness.presentedError == nil)
    }

    /// The reload's answer is the backend's, which may not have caught up: the cards stay gone either way only
    /// when it leaves them out, so the local drop is what the user sees first.
    @Test func theCardsLeaveBeforeTheReloadAnswers() async {
        let viewModel = await openInbox([invite, othersInvite], blocks: makeBlocks())
        harness.inboxRepository.pageError = AppError.network

        await viewModel.block(noor)

        #expect(harness.inbox.items.map(\.id) == ["i4"], "dropped at once, whatever the reload did")
    }

    @Test func aRefusedBlockReachesThePopupAndKeepsTheCards() async {
        let viewModel = await openInbox([invite], blocks: makeBlocks())

        moderation.error = AppError.blockLimitReached
        await viewModel.block(noor)

        #expect(harness.presentedError == .blockLimitReached && harness.inbox.items == [invite])
        #expect(harness.inboxRepository.pageRequests.count == 1, "nothing to read again")
        #expect(harness.inboxLogs(.warning).mentioning("Blocking invite sender", "u-noor").count == 1)
        #expect(harness.inboxLogs(.error).isEmpty, "a full list is a refusal the screen expects")

        moderation.error = AppError.network
        await viewModel.block(noor)
        #expect(harness.inboxLogs(.error).mentioning("Blocking invite sender", "u-noor").count == 1)
        #expect(harness.inbox.items == [invite])
    }
}

/// Whose item an inbox item is: what a card's menu names and what a block hides.
@MainActor
struct InboxItemSenderTests {
    private let harness = GroupHarness()

    private func bookingNotice(_ id: String, for role: BookingRole) -> InboxItem {
        let payload = BookingNoticePayload(bookingId: "b1",
                                           coachId: "u-coach",
                                           coachName: "Marta Kowalska",
                                           bookerId: "u-booker",
                                           bookerName: "Piotr",
                                           offerName: "Private lesson",
                                           minutes: 60,
                                           startsAt: Date(timeIntervalSince1970: 1_800_003_600),
                                           recipientRole: role)
        return InboxItem(id: id, kind: .bookingRequested, createdAt: Date(timeIntervalSince1970: 1_800_000_000), booking: payload)
    }

    @Test func everyInviteNamesItsSenderAndNothingElseDoes() {
        #expect(InboxItem.invite().inviteSender == InviteSender(id: "u-noor", name: "Noor"))
        #expect(InboxItem.tournamentInvite(inviterName: "Sam").inviteSender == InviteSender(id: "u-sam", name: "Sam"))
        #expect(InboxItem.eventInvite(inviterName: "Lea").inviteSender == InviteSender(id: "u-lea", name: "Lea"))
        #expect(InboxItem.reminder().inviteSender == nil && InboxItem.eventCancelled().inviteSender == nil)
        #expect(bookingNotice("i9", for: .coach).inviteSender == nil, "a notice is no invite: its card has no menu")
    }

    @Test func theCounterpartIsTheSenderOrTheBookingsOtherSide() {
        #expect(InboxItem.invite().counterpartUserID == "u-noor")
        #expect(bookingNotice("i9", for: .coach).counterpartUserID == "u-booker", "written for the coach: the client")
        #expect(bookingNotice("i9", for: .booker).counterpartUserID == "u-coach")
        #expect(InboxItem.reminder().counterpartUserID == nil && InboxItem.groupOwnershipTransferred().counterpartUserID == nil)
    }

    @Test func theStoreDropsWhatABlockedPersonSentAndLogsItOnce() async {
        let fromClient = bookingNotice("i5", for: .coach)
        let viewModel = await harness.openInbox([.reminder(id: "i1"), .invite(id: "i2"), fromClient])
        _ = viewModel

        harness.inbox.dropItems(of: "u-booker")
        harness.inbox.dropItems(of: "u-booker")
        harness.inbox.dropItems(of: "u-nobody")

        #expect(harness.inbox.items.map(\.id) == ["i1", "i2"])
        #expect(harness.inboxLogs(.info).mentioning("Dropped 1 items").count == 1, "a second drop finds nothing and says nothing")
    }
}
