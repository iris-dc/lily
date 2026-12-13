import Foundation
import Testing
@testable import lily

/// The mock world's rules for an approval's message, the coach's usual text and the meeting point, as the
/// backend has them.
@MainActor
struct MockInvitationRulesTests {
    private static let message = "See you at the clubhouse door."

    private let coaching = MockCoachWorld(callerIsCoach: true)
    private var mock: MockCoachRepository { coaching.mock }
    private let piotr = MockCoachFixtures.piotrRequestID
    private let sara = MockCoachFixtures.saraRequestID

    @Test func anApprovalKeepsTheMessageTheCoachSent() async throws {
        let approved = try await mock.approve(id: piotr, message: "  \(Self.message)\n")
        #expect(approved.status == .approved && mock.invitationMessage(for: piotr) == Self.message)

        _ = try await mock.approve(id: sara, message: "   ")
        #expect(mock.invitationMessage(for: sara) == nil, "a blank message counts as none")
        #expect(!coaching.logger.entries.contains { $0.message.contains("clubhouse") }, "ids only")
    }

    /// A repeated approval answers the booking again and sends nothing: the first message stands.
    @Test func aRepeatedApprovalKeepsTheFirstMessage() async throws {
        let approved = try await mock.approve(id: piotr, message: Self.message)
        let again = try await mock.approve(id: piotr, message: "Another one")
        let plain = try await mock.approve(id: piotr, message: nil)

        #expect(again == approved && plain == approved && mock.invitationMessage(for: piotr) == Self.message)
        #expect(coaching.logger.count(in: .coaches, at: .info, mentioning: "approved") == 1, "approved once")
    }

    /// Over its length the message is a bare `400` and nothing is approved; the length is the backend's, in
    /// code points.
    @Test func aMessageOverTheLimitApprovesNothing() async throws {
        let limit = AppConfig.Coaches.invitationLimit
        let tooLong = String(repeating: "a", count: limit + 1)

        await #expect(throws: AppError.bookingActionFailed) { try await mock.approve(id: piotr, message: tooLong) }
        let status = try await mock.booking(id: piotr).status
        #expect(status == .pending && mock.invitationMessage(for: piotr) == nil)

        let atTheLimit = String(repeating: "🎾", count: limit)
        _ = try await mock.approve(id: piotr, message: atTheLimit)
        #expect(mock.invitationMessage(for: piotr) == atTheLimit)
    }

    /// The order is the backend's: a guest is refused before the message is read, and the message's length is
    /// judged before the booking is looked at.
    @Test func anApprovalsRefusalsComeInTheBackendsOrder() async throws {
        let tooLong = String(repeating: "a", count: AppConfig.Coaches.invitationLimit + 1)

        await #expect(throws: AppError.bookingActionFailed) { try await mock.approve(id: "no-such-booking", message: tooLong) }
        await #expect(throws: AppError.bookingNotFound) { try await mock.approve(id: "no-such-booking", message: Self.message) }

        coaching.identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired) { try await mock.approve(id: piotr, message: tooLong) }
        await #expect(throws: AppError.sessionExpired) { try await mock.approve(id: piotr, message: Self.message) }
    }

    /// A refused approval keeps no message: the person who booked answers nothing, and a request that is not
    /// pending is not approved.
    @Test func aRefusedApprovalKeepsNoMessage() async throws {
        let declined = try await mock.decline(id: sara)
        #expect(declined.status == .declined)

        await #expect(throws: AppError.bookingNotPending) { try await mock.approve(id: sara, message: Self.message) }
        await #expect(throws: AppError.notYourBooking) {
            try await mock.approve(id: MockCoachFixtures.callerPendingBookingID, message: Self.message)
        }
        #expect(mock.invitationMessage(for: sara) == nil)
        #expect(mock.invitationMessage(for: MockCoachFixtures.callerPendingBookingID) == nil)
    }

    /// What the fixtures say a coach sent with an approval is there from the start.
    @Test func theSeededInvitationsAreAnswered() {
        #expect(!MockCoachFixtures.seededInvitations.isEmpty)
        for (bookingID, text) in MockCoachFixtures.seededInvitations {
            #expect(mock.invitationMessage(for: bookingID) == text)
        }
        #expect(mock.invitationMessage(for: piotr) == nil, "a request nobody answered has none")
    }

    /// The usual text is the owner's alone: their own coach carries it, the coach as anyone reads it never.
    @Test func theUsualTextIsReadByTheOwnerAlone() async throws {
        let loaded = try await mock.coach()
        let own = try #require(loaded)
        #expect(own.invitationText == MockCoachFixtures.callerInvitation)

        let asAnyone = try await mock.coach(id: TestFixtures.user.id)
        let listed = try await mock.coaches(near: nil, type: nil)
        #expect(asAnyone.invitationText == nil && asAnyone.meetingPoint == own.meetingPoint)
        #expect(listed.contains { $0.id == TestFixtures.user.id } && listed.allSatisfy { $0.invitationText == nil })
    }

    @Test func theUsualTextIsSavedTrimmedAndClearedByABlankOne() async throws {
        try await mock.saveInvitation("  Bring water.\n")
        #expect(try await mock.coach()?.invitationText == "Bring water.")

        try await mock.saveInvitation("   ")
        #expect(try await mock.coach()?.invitationText == nil)
        try await mock.saveInvitation("Bring water.")
        try await mock.saveInvitation(nil)
        #expect(try await mock.coach()?.invitationText == nil)
        #expect(!coaching.logger.entries.contains { $0.message.contains("Bring water") }, "ids only")
    }

    /// Like the backend, and in its order: a guest is refused first, a text over its length is a bare `400`
    /// whoever sends it, and only then has someone who is no coach no usual text.
    @Test func theUsualTextsRefusals() async throws {
        let limit = AppConfig.Coaches.invitationLimit
        let tooLong = String(repeating: "a", count: limit + 1)
        await #expect(throws: AppError.coachUpdateFailed) { try await mock.saveInvitation(tooLong) }
        #expect(try await mock.coach()?.invitationText == MockCoachFixtures.callerInvitation, "left as it was")
        let atTheLimit = String(repeating: "🎾", count: limit)
        try await mock.saveInvitation(atTheLimit)
        #expect(try await mock.coach()?.invitationText == atTheLimit, "the length is counted in code points")

        let nobody = MockCoachWorld().mock
        await #expect(throws: AppError.coachNotFound) { try await nobody.saveInvitation("Bring water.") }
        await #expect(throws: AppError.coachUpdateFailed) { try await nobody.saveInvitation(tooLong) }
        coaching.identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired) { try await mock.saveInvitation("Bring water.") }
        await #expect(throws: AppError.sessionExpired) { try await mock.saveInvitation(tooLong) }
    }

    /// The profile's save is another route: it sets the meeting point with the rest and leaves the usual text.
    @Test func aProfileSaveSetsTheMeetingPointAndKeepsTheUsualText() async throws {
        // The coach as stored: a save that dropped an offer a live pack names would be refused.
        let own = try #require(try await mock.coach())
        var draft = CoachDraft(coach: own)
        draft.meetingPoint = "  Gate B, by the car park "

        let saved = try await mock.save(draft)
        #expect(saved.meetingPoint == "Gate B, by the car park")
        #expect(saved.invitationText == MockCoachFixtures.callerInvitation)

        draft.meetingPoint = "  "
        #expect(try await mock.save(draft).meetingPoint == nil, "a blank one is none")
        #expect(try await mock.coach()?.invitationText == MockCoachFixtures.callerInvitation)
    }

    /// A booking carries the meeting point as its coach had it when the request was made, whatever the coach
    /// sets afterwards.
    @Test func aRequestTakesTheMeetingPointFromItsCoach() async throws {
        let asked = try await mock.request(coaching.martaRequest("2026-12-07", "19:00"))
        #expect(asked.meetingPoint == MockCoachFixtures.martaMeetingPoint)

        let earlier = try await mock.booking(id: piotr)
        let own = try #require(try await mock.coach())
        var draft = CoachDraft(coach: own)
        draft.meetingPoint = "Gate B"
        _ = try await mock.save(draft)
        #expect(try await mock.booking(id: piotr).meetingPoint == earlier.meetingPoint)
        #expect(earlier.meetingPoint == MockCoachFixtures.callerMeetingPoint)
    }
}
