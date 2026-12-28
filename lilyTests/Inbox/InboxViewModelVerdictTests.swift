import Foundation
import SwiftUI
import Testing
@testable import lily

/// An invite the backend will not let the caller accept any more, although it may go on listing it as pending
/// until its date: its sender lost the right to invite, an admin withdrew it, or the host of the game took the
/// caller out since. The popup says which, and the card reads expired from then on.
@MainActor
struct InboxViewModelVerdictTests {
    private let harness = GroupHarness()
    private let invite = InboxItem.invite(id: "i1")
    private let gameInvite = InboxItem.eventInvite(id: "i2", eventID: "e1")

    /// `409 INVITE_EXPIRED` on an accept: said, the inbox read again (the backend still lists the invite pending),
    /// and the card offers nothing more, whatever a later page says.
    @Test func anInviteThatIsNoLongerValidReadsExpiredOnItsCard() async {
        let viewModel = await harness.openInbox([invite])
        #expect(viewModel.statusCaption(for: invite) == nil, "open: Accept and Decline show")
        harness.inboxRepository.acceptError = AppError.inviteExpired
        harness.inboxRepository.pages = [.fixture([invite]), .fixture([invite])]

        await viewModel.accept(invite)

        #expect(harness.presentedError == .inviteExpired && harness.inbox.items == [invite])
        #expect(viewModel.statusCaption(for: invite) == "Expired")
        #expect(harness.inboxLogs(.info).mentioning("i1", "no longer valid").count == 1)
        #expect(harness.store.groups.isEmpty && harness.navigation.chatPath.isEmpty, "nobody was admitted anywhere")

        await viewModel.refresh()
        #expect(harness.inbox.items.first?.invite?.status == .pending && viewModel.statusCaption(for: invite) == "Expired")
    }

    /// `403 BANNED` on the accept of an event invite is the host's removal, not a group's ban: the popup speaks of
    /// the event, and the older invite is dead.
    @Test func anEventInviteAfterTheHostsRemovalSaysSoAndReadsExpired() async {
        let viewModel = await harness.openInbox([gameInvite])
        harness.inboxRepository.acceptError = AppError.bannedFromGroup
        harness.inboxRepository.pages = [.fixture([gameInvite])]

        await viewModel.accept(gameInvite)

        #expect(harness.presentedError == .eventRemoval(.removedByHost))
        #expect(viewModel.statusCaption(for: gameInvite) == "Expired" && harness.eventChanges.version == 0)
        #expect(harness.inboxLogs(.warning).mentioning("i2", "accept failed").count == 1 && harness.inboxLogs(.error).isEmpty)
    }

    /// The same code on a group invite is the group's ban: its own copy, and the card is not judged by it.
    @Test func aGroupsBanKeepsItsMeaning() async {
        let viewModel = await harness.openInbox([invite])
        harness.inboxRepository.acceptError = AppError.bannedFromGroup

        await viewModel.accept(invite)

        #expect(harness.presentedError == .bannedFromGroup && viewModel.statusCaption(for: invite) == nil)
    }

    /// Every other card reads as its answer and its dates say, and the mark goes with the session.
    @Test func theCaptionFollowsTheAnswerAndTheDatesOtherwise() async {
        let accepted = InboxItem.invite(id: "i3", status: .accepted)
        let lapsed = InboxItem.invite(id: "i4", expiresAt: Date(timeIntervalSince1970: 1_700_000_000))
        let viewModel = await harness.openInbox([invite, accepted, lapsed, .reminder(id: "i5")])

        #expect(viewModel.statusCaption(for: accepted) == "You joined" && viewModel.statusCaption(for: lapsed) == "Expired")
        #expect(viewModel.statusCaption(for: .reminder(id: "i5")) == nil)

        harness.inbox.noteRefused("i1")
        harness.inbox.noteRefused("i3")
        #expect(viewModel.statusCaption(for: invite) == "Expired")
        #expect(viewModel.statusCaption(for: accepted) == "You joined", "an answered invite keeps its answer")
        harness.inbox.sessionDidEnd()
        #expect(viewModel.statusCaption(for: invite) == nil && !harness.inbox.isRefused("i1"))
    }
}
