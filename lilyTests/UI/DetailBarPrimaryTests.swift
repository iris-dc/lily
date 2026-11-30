import Testing
@testable import lily

/// The detail bar's primary slot: the caller's own action first, then the chat, then the invite.
struct DetailBarPrimaryTests {
    @Test func theSlotGoesToTheActionThenTheChatThenTheInvite() {
        #expect(DetailBarPrimary(offersAction: true, canOpenChat: true, canInvite: true) == .action)
        #expect(DetailBarPrimary(offersAction: false, canOpenChat: true, canInvite: true) == .chat)
        #expect(DetailBarPrimary(offersAction: false, canOpenChat: false, canInvite: true) == .invite,
                "a detail opened from its chat offers no chat: the invite must not be left a lone circle")
        #expect(DetailBarPrimary(offersAction: false, canOpenChat: false, canInvite: false) == .none)
    }
}
