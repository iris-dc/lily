import Foundation
import Testing
@testable import lily

struct GroupConfirmationTests {
    @Test func leaveAndDeleteNameTheGroupAndTheirButtons() {
        #expect(GroupConfirmation.leave.title(groupName: "Kickers").contains("Kickers"))
        #expect(GroupConfirmation.delete.title(groupName: "Kickers").contains("Kickers"))
        #expect(GroupConfirmation.leave.buttonTitle == "Leave group")
        #expect(GroupConfirmation.delete.buttonTitle == "Delete group")
    }

    /// Leaving a private group takes its events with it, and the question says so; a public group's stay, and
    /// neither a room nor another question says anything more.
    @Test func leavingAPrivateGroupSaysWhatGoesWithIt() {
        let privateGroup = SportGroup.fixture(visibility: .private, role: .member)
        let message = GroupConfirmation.leave.message(in: privateGroup)

        #expect(message == "You'll leave its events and tournaments, and the ones you host or run in it will be cancelled.")
        #expect(GroupConfirmation.leave.message(in: .fixture(role: .member)) == nil)
        #expect(GroupConfirmation.delete.message(in: privateGroup) == nil)
        #expect(GroupConfirmation.remove(.fixture(userId: "u-2")).message(in: privateGroup) == nil)
        #expect(GroupConfirmation.leave.message(in: .fixture(visibility: .private, role: .member, kind: .groupChat)) == nil)
    }

    @Test func removeAndBanNameTheMemberNotTheGroup() {
        let member = GroupMember.fixture(userId: "u-2")

        let removal = GroupConfirmation.remove(member).title(groupName: "Kickers")
        let ban = GroupConfirmation.ban(member).title(groupName: "Kickers")

        #expect(removal.contains("Member u-2") && !removal.contains("Kickers"))
        #expect(ban.contains("Member u-2") && !ban.contains("Kickers"))
        #expect(GroupConfirmation.remove(member).buttonTitle == "Remove")
        #expect(GroupConfirmation.ban(member).buttonTitle == "Ban")
    }

    @Test func confirmationsOnTheSameMemberStayDistinct() {
        let member = GroupMember.fixture(userId: "u-2")

        #expect(GroupConfirmation.remove(member) != GroupConfirmation.ban(member))
        #expect(GroupConfirmation.remove(member).id != GroupConfirmation.ban(member).id)
    }
}
