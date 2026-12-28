import Foundation
import Testing
@testable import lily

struct TournamentConfirmationTests {
    @Test func eachConfirmationHasItsWords() {
        let entry = TournamentEntry.fixture(id: "e", name: "Görli Giants")
        #expect(TournamentConfirmation.start.title(name: "Kickers Cup") == "Start Kickers Cup?")
        #expect(TournamentConfirmation.start.message(entries: "5 of 8 teams")
            == "5 of 8 teams are in. Registration closes and the matches are drawn.")
        #expect(TournamentConfirmation.start.buttonTitle == "Start tournament" && !TournamentConfirmation.start.isDestructive)
        #expect(TournamentConfirmation.cancel.title(name: "Kickers Cup").hasPrefix("Cancel Kickers Cup?"))
        #expect(TournamentConfirmation.cancel.message(entries: "x") == nil)
        #expect(TournamentConfirmation.cancel.isDestructive)
        #expect(TournamentConfirmation.leave.buttonTitle == "Leave tournament" && TournamentConfirmation.leave.isDestructive)
        let removal = TournamentConfirmation.removeEntry(entry)
        #expect(removal.title(name: "Kickers Cup") == "Remove Görli Giants from the tournament?")
        #expect(TournamentConfirmation.removeEntry(entry).buttonTitle == "Remove entry")
    }

    /// The chat of a started tournament: both questions name the chat, never the tournament, and say what stays.
    @Test func theChatsConfirmationsSayWhatStays() {
        let leave = TournamentConfirmation.leaveRoom
        #expect(leave.title(name: "Tuesday Table Tennis") == "Leave this tournament's chat?")
        #expect(leave.message(entries: "x") == "You stay in the tournament and keep your matches. You can rejoin the chat later.")
        #expect(leave.buttonTitle == "Leave chat" && leave.isDestructive)

        let removal = TournamentConfirmation.removeFromRoom(EntryMember(userId: "u-2", displayName: "Dev"))
        #expect(removal.title(name: "Kickers Cup") == "Remove Dev from the chat?")
        #expect(removal.message(entries: "x")
            == "They stay in the tournament and keep their matches, but can't come back to the chat until you let them.")
        #expect(removal.buttonTitle == "Remove from chat" && removal.isDestructive)
        #expect(AppBranding.Tournaments.Room.rejoin == "Rejoin chat")
    }

    /// The undo of that removal: it names the player, says that nobody is put back or told, and is no
    /// destructive act.
    @Test func lettingAPlayerBackSaysThatTheyRejoinThemselvesAndAreNotTold() {
        let removed = RoomRemoval(userId: "u-2", displayName: "Dev", leftAt: Date(timeIntervalSince1970: 1_799_000_000))
        let undo = TournamentConfirmation.letBackIntoRoom(removed)
        #expect(undo.title(name: "Kickers Cup") == "Let Dev back into the chat?")
        #expect(undo.message(entries: "x")
            == "They can rejoin the chat themselves. The app doesn't tell them, so let them know.")
        #expect(undo.buttonTitle == "Let back" && !undo.isDestructive)
        #expect(AppBranding.Tournaments.Room.letBackIntoChat == "Let back into chat")
        #expect(AppBranding.Tournaments.Room.removals == "Removed from chat")
    }
}
