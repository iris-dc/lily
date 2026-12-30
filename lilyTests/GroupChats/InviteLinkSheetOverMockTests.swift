import Foundation
import Testing
@testable import lily

/// The invite link sheet over the mock backend, which ends links by Laurel's rules: a link that died while the
/// session held it is found dead when the sheet opens again, and the sheet then shows one that joins.
@MainActor
struct InviteLinkSheetOverMockTests {
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let harness = GroupHarness()
    private let links = InviteLinkMemory()
    private let groups: MockGroupRepository
    private let chats: MockGroupChatRepository
    private let friday = MockGroupChatFixtures.fridayPadelID

    init() {
        groups = MockGroupRepository(identity: identity, logger: harness.logger)
        chats = MockGroupChatRepository(groups: groups, identity: identity, logger: harness.logger)
    }

    /// The sheet as it opens: a view model of its own over the session's memory, reaching the mock backend
    /// through `connection`, when one is given.
    private func openedSheet(for chat: SportGroup,
                             over connection: UnsteadyGroupChats? = nil) async -> GroupChatInviteLinkViewModel {
        let sheet = GroupChatInviteLinkViewModel(chat: chat,
                                                 repository: connection ?? chats,
                                                 links: links,
                                                 pasteboard: harness.pasteboard,
                                                 errorCenter: harness.errorCenter,
                                                 logger: harness.logger,
                                                 tryAgainDelay: .zero)
        await sheet.load()
        return sheet
    }

    private func joins(_ link: URL?) async -> Bool {
        guard let token = link.flatMap(GroupChatInviteLink.init(url:))?.token else { return false }
        return (try? await chats.previewInvite(token: token)) != nil
    }

    /// The owner resets on another phone. This phone's sheet held the link from before: opened again, it
    /// shows a link that joins, not the dead one.
    @Test func aLinkTheOwnersOtherPhoneResetIsReplacedWhenTheSheetOpensAgain() async throws {
        let people = [MockGroupFixtures.memberID(for: "Marta"), MockGroupFixtures.memberID(for: "Jonas")]
        let chat = try await chats.create(GroupChatDraft(name: "Sunday five", memberIDs: people))
        let held = await openedSheet(for: chat).link
        #expect(await joins(held))

        _ = try await chats.resetInviteLink(chatID: chat.id)
        #expect(await joins(held) == false && links.link(of: chat.id) == held, "dead, and the session still holds it")
        let again = await openedSheet(for: chat)

        #expect(again.link != held && again.phase == .arrived && links.link(of: chat.id) == again.link)
        #expect(await joins(again.link) && harness.presentedError == nil)
    }

    /// A member's link is the chat's oldest once enough others have each asked for one: the cap ended it, and
    /// the member's sheet, opened again, shows one that joins.
    @Test func aLinkTheChatsCapEndedIsReplacedWhenTheSheetOpensAgain() async throws {
        let chat = try await groups.group(id: friday)
        let held = await openedSheet(for: chat).link
        for other in 0..<AppConfig.InviteLinks.maxLivePerChat {
            identity.currentUserID = "another-member-\(other)"
            _ = try await chats.inviteLink(chatID: friday)
        }
        identity.currentUserID = TestFixtures.user.id
        #expect(await joins(held) == false && links.link(of: friday) == held)

        let again = await openedSheet(for: chat)

        #expect(again.link != held && links.link(of: friday) == again.link)
        #expect(await joins(again.link) && harness.presentedError == nil)
    }

    /// The owner taps Reset with no connection: neither the reset nor its repeat leaves the phone, so every
    /// link of the chat still joins. The sheet shows none of them as the chat's, and its "Try again", back
    /// online, makes the reset: one link is left, the one on screen, and the ones the owner meant to end are
    /// dead. The same holds for a sheet that was closed and opened again in between.
    @Test(arguments: [false, true])
    func aResetTappedOfflineIsMadeByTheRetry(sheetIsOpenedAgain: Bool) async throws {
        let people = [MockGroupFixtures.memberID(for: "Marta"), MockGroupFixtures.memberID(for: "Jonas")]
        let chat = try await chats.create(GroupChatDraft(name: "Sunday five", memberIDs: people))
        let connection = UnsteadyGroupChats(over: chats)
        var sheet = await openedSheet(for: chat, over: connection)
        let owners = sheet.link
        identity.currentUserID = people[0]
        let members = try await chats.inviteLink(chatID: chat.id)
        identity.currentUserID = TestFixtures.user.id

        connection.isOffline = true
        await sheet.reset()
        #expect(harness.presentedError == .network && connection.refused == 2, "the reset and its one repeat")
        #expect(sheet.link == nil && sheet.phase == .failed && links.link(of: chat.id) == nil)
        let stillJoin = await [joins(owners), joins(members)]
        #expect(stillJoin == [true, true] && chats.inviteLinks[chat.id]?.count == 2, "nothing was ended")

        harness.errorCenter.dismiss()
        connection.isOffline = false
        if sheetIsOpenedAgain {
            sheet = await openedSheet(for: chat, over: connection)
            #expect(sheet.link == nil && sheet.phase == .failed && chats.inviteLinks[chat.id]?.count == 2,
                    "the opening shows no link, asks for none and resets nothing")
        }
        await sheet.retry()

        #expect(sheet.phase == .arrived && links.link(of: chat.id) == sheet.link && harness.presentedError == nil)
        #expect(chats.inviteLinks[chat.id]?.count == 1, "one link is left")
        let join = await [joins(sheet.link), joins(owners), joins(members)]
        #expect(join == [true, false, false], "the reset's link joins; the links meant to end are dead")
        #expect(sheet.link != owners && sheet.link != members)
    }

    /// A link nothing ended is the one the sheet goes on showing, and no link of the chat is spent on it.
    @Test func aLinkThatStillJoinsIsShownAgainAndNoneIsSpent() async throws {
        let chat = try await groups.group(id: friday)
        let held = await openedSheet(for: chat).link
        let live = chats.inviteLinks[friday]?.count

        let again = await openedSheet(for: chat)

        #expect(again.link == held && held != nil && chats.inviteLinks[friday]?.count == live)
    }
}
