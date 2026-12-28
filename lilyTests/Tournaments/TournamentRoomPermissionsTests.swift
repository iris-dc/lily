import Foundation
import Testing
@testable import lily

/// What the detail offers of a tournament's chat once registration is over: a player leaves it and comes back on
/// their own, the organiser takes players out of it, and a player who is out of it is offered no chat to open.
struct TournamentRoomPermissionsTests {
    private let me = TestFixtures.user.id
    private let now = Date(timeIntervalSince1970: 1_799_000_000)
    private let pastRegistration: [TournamentStatus] = [.inProgress, .completed, .cancelled]

    private func permissions(for tournament: Tournament,
                             as userID: String?,
                             room: TournamentRoomStanding = .member,
                             chatEnabled: Bool = true,
                             context: GroupDetailContext = .standalone) -> TournamentPermissions {
        TournamentPermissions(tournament: tournament,
                              userID: userID,
                              now: now,
                              chatEnabled: chatEnabled,
                              context: context,
                              room: room)
    }

    @Test func aPlayerInTheChatOfATournamentPastRegistrationMayLeaveIt() {
        for status in pastRegistration {
            let player = permissions(for: .fixture(status: status, myEntryId: "e1"), as: me)
            #expect(player.canLeaveRoom && player.canOpenChat && !player.canRejoinRoom, "\(status)")
            #expect(player.showsMenu, "the menu holds the leave: \(status)")
        }
    }

    /// Until the start the room is left by leaving the tournament, whatever anything says of the room.
    @Test func whileRegistrationIsOpenTheChatGoesWithTheEntry() {
        for room in [TournamentRoomStanding.member, .left, .removed] {
            let entrant = permissions(for: .fixture(myEntryId: "e1"), as: me, room: room)
            #expect(!entrant.canLeaveRoom && !entrant.canRejoinRoom && entrant.canOpenChat, "\(room)")
        }
    }

    @Test func aPlayerWhoIsOutOfTheChatIsOfferedTheWayBackAndNoChat() {
        for status in pastRegistration {
            let player = permissions(for: .fixture(status: status, myEntryId: "e1"), as: me, room: .left)
            #expect(player.canRejoinRoom && !player.canOpenChat && !player.canLeaveRoom, "\(status)")
        }
    }

    @Test func aPlayerTheOrganiserTookOutIsOfferedNothingOfTheChat() {
        let player = permissions(for: .fixture(status: .inProgress, myEntryId: "e1"), as: me, room: .removed)
        #expect(!player.canRejoinRoom && !player.canOpenChat && !player.canLeaveRoom)
        #expect(player.canReport, "the rest of the detail is theirs as before")
    }

    /// The organiser holds the room for as long as the tournament stands, playing or not, whatever is said of it.
    @Test func theOrganiserNeverLeavesAndTakesPlayersOutOnceRegistrationIsOver() {
        #expect(!permissions(for: .fixture(organizerUserId: me), as: me).canRemoveFromRoom, "entries are removed instead")
        for status in pastRegistration {
            for entry in [nil, "e1"] as [String?] {
                let tournament = Tournament.fixture(status: status, organizerUserId: me, myEntryId: entry)
                let organiser = permissions(for: tournament, as: me, room: .left)
                #expect(organiser.canRemoveFromRoom && organiser.canOpenChat, "\(status)")
                #expect(!organiser.canLeaveRoom && !organiser.canRejoinRoom, "\(status)")
            }
        }
    }

    /// The organiser's list of the players they took out sits in the menu, so the menu stands for as long as
    /// the chat does: also once the tournament is over, when nothing else of the organiser's is left in it.
    @Test func theOrganisersMenuStandsWhileTheyMayLetPlayersBack() {
        for status in [TournamentStatus.completed, .cancelled] {
            let over = permissions(for: .fixture(status: status, organizerUserId: me), as: me)
            #expect(!over.canEdit && !over.canCancel && over.canRemoveFromRoom && over.showsMenu, "\(status)")
            let silent = permissions(for: .fixture(status: status, organizerUserId: me), as: me, chatEnabled: false)
            #expect(!silent.showsMenu, "no chat, nothing to list: \(status)")
        }
    }

    @Test func onlyTheOrganiserTakesPlayersOut() {
        #expect(!permissions(for: .fixture(status: .inProgress, myEntryId: "e1"), as: me).canRemoveFromRoom, "a player")
        #expect(!permissions(for: .fixture(status: .inProgress), as: me).canRemoveFromRoom, "an outsider")
        #expect(!permissions(for: .fixture(status: .inProgress, organizerUserId: me), as: nil).canRemoveFromRoom, "a guest")
    }

    @Test func outsidersAndGuestsAreOfferedNothingOfTheChat() {
        for room in [TournamentRoomStanding.member, .left] {
            let outsider = permissions(for: .fixture(status: .inProgress), as: me, room: room)
            #expect(!outsider.canLeaveRoom && !outsider.canRejoinRoom && !outsider.canOpenChat, "\(room)")
            #expect(permissions(for: .fixture(status: .inProgress), as: nil, room: room) == .none, "a guest: \(room)")
        }
    }

    /// The chat's own detail is where a player leaves it from; the way back stands where the chat's entry does,
    /// and that screen has none.
    @Test func fromTheChatItselfTheLeaveStaysAndTheWayBackDoesNot() {
        let playing = Tournament.fixture(status: .inProgress, myEntryId: "e1")
        let inChat = permissions(for: playing, as: me, context: .fromChat)
        #expect(inChat.canLeaveRoom && !inChat.canOpenChat)
        #expect(!permissions(for: playing, as: me, room: .left, context: .fromChat).canRejoinRoom)
    }

    @Test func withChatSwitchedOffNothingOfTheRoomIsOffered() {
        let player = permissions(for: .fixture(status: .inProgress, myEntryId: "e1"), as: me, chatEnabled: false)
        #expect(!player.canLeaveRoom && !player.canOpenChat)
        let left = permissions(for: .fixture(status: .inProgress, myEntryId: "e1"), as: me, room: .left, chatEnabled: false)
        #expect(!left.canRejoinRoom)
        let organiser = permissions(for: .fixture(status: .inProgress, organizerUserId: me), as: me, chatEnabled: false)
        #expect(!organiser.canRemoveFromRoom)
    }

    /// A status a newer backend sends is not known to be past registration: the room's rules are not guessed.
    @Test func aStatusThisBuildDoesNotKnowOffersNothingOfTheRoom() {
        let paused = Tournament.fixture(status: .unknown("paused"), myEntryId: "e1")
        let player = permissions(for: paused, as: me, room: .left)
        #expect(!player.canLeaveRoom && !player.canRejoinRoom && player.canOpenChat)
        #expect(!permissions(for: .fixture(status: .unknown("paused"), organizerUserId: me), as: me).canRemoveFromRoom)
    }

    @Test func theRoomIsAPlayersOwnOncePastRegistration() {
        #expect(Tournament.fixture(status: .inProgress, myEntryId: "e1").hasRoomOfItsOwn(for: me))
        #expect(Tournament.fixture(status: .cancelled, myEntryId: "e1").hasRoomOfItsOwn(for: me))
        #expect(!Tournament.fixture(myEntryId: "e1").hasRoomOfItsOwn(for: me), "registration")
        #expect(!Tournament.fixture(status: .inProgress).hasRoomOfItsOwn(for: me), "no player")
        #expect(!Tournament.fixture(status: .inProgress, myEntryId: "e1").hasRoomOfItsOwn(for: nil), "a guest")
        #expect(!Tournament.fixture(status: .inProgress, organizerUserId: me, myEntryId: "e1").hasRoomOfItsOwn(for: me),
                "the organiser, playing or not")
        #expect(TournamentStatus.inProgress.isPastRegistration && TournamentStatus.completed.isPastRegistration)
        #expect(!TournamentStatus.registration.isPastRegistration && !TournamentStatus.unknown("paused").isPastRegistration)
    }

    /// What the room answers is "in" or "out"; it cannot tell a removal from a departure, so a removal learnt on
    /// the screen is not unlearnt by it.
    @Test func theRoomsAnswerNeverUnlearnsARemoval() {
        var state = TournamentRoomState()
        state.note(holdsCaller: false)
        #expect(state.read == .left)
        state.note(holdsCaller: true)
        #expect(state.read == .member)
        state.read = .removed
        state.note(holdsCaller: false)
        #expect(state.read == .removed)
        state.note(holdsCaller: true)
        #expect(state.read == .member, "a room that holds them is the last word")
    }
}
