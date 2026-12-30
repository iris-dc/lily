import Foundation

/// The invite links this session was answered, one a chat. The backend keeps no link it could answer again: every
/// ask makes a new one, and a chat holds only so many (`AppConfig.InviteLinks.maxLivePerChat`). So the link a
/// sheet was answered is kept for the next opening of the sheet, in memory alone: a link lets its holder into
/// the chat, and is written nowhere.
protocol InviteLinkKeeping: AnyObject {
    func link(of chatID: String) -> URL?
    /// The link a request was answered: it is the one held, and no reset is owed any more.
    func keep(_ link: URL, of chatID: String)
    /// The link held may no longer join: nothing is held, and the next ask is answered a new one.
    func forget(chatID: String)
    /// Whether the person asked for a reset of the chat's links that nothing has settled since.
    func owesReset(of chatID: String) -> Bool
    /// A reset the person asked for went unanswered: no link is held, and none is asked for in its place, since an
    /// ask ends no link. The reset is owed until one is answered, or is refused for good (`settleReset`).
    func noteResetOwed(of chatID: String)
    /// The reset owed is off: the backend's word is that this person resets nothing here.
    func settleReset(of chatID: String)
}
