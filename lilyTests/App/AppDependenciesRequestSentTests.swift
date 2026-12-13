import Foundation
import Testing
@testable import lily

/// "Say hello" through the composition root, on the mock world: the schedule page is given the way to write to a
/// coach, and what is written from a request that was sent stands in the conversation with its coach and moves
/// that conversation in the caller's chats.
@MainActor
struct AppDependenciesRequestSentTests {
    @Test func theSchedulePageIsGivenTheWayToWriteToItsCoach() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myBookings.loadIfStale()
        let request = try #require(dependencies.myBookings.booking(id: MockCoachFixtures.callerPendingBookingID))
        let marta = try await dependencies.coachRepository.coach(id: MockCoachFixtures.martaID)

        let schedule = dependencies.makeCoachScheduleViewModel(for: CoachScheduleDestination(coach: marta))

        let messaging = try #require(schedule.messaging, "without it a request that was sent offers no Say hello")
        #expect(messaging.offersChat(for: request, as: .booker))
    }

    @Test func aFirstMessageFromARequestThatWasSentStandsInTheConversationWithItsCoach() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myBookings.loadIfStale()
        await dependencies.myGroups.reload()
        let request = try #require(dependencies.myBookings.booking(id: MockCoachFixtures.callerPendingBookingID))
        let model = RequestSentModel(booking: request,
                                     moment: .now,
                                     messaging: dependencies.makeSessionMessenger(),
                                     logger: dependencies.logger)
        #expect(model.offersHello)

        await model.send(.firstSession)
        model.text = "See you on court"
        await model.sendText()

        #expect(model.isSent(.firstSession) && model.text.isEmpty && dependencies.errorCenter.current == nil)
        let conversation = try #require(await dependencies.makeConversationStarter().start(with: MockCoachFixtures.martaID))
        let rows = try await dependencies.chatRepository.newest(groupID: conversation.id).items
        let caller = dependencies.identity.currentUserID
        let written = rows.filter { $0.kind == .text && $0.isSent(by: caller) }.suffix(2)
        #expect(written.map(\.text) == [HelloLine.firstSession.text, "See you on court"])
        let listed = try #require(dependencies.myGroups.groups.first { $0.id == conversation.id })
        #expect(listed.lastMessageId == written.last?.id, "the caller's chats heard of the message without a reload")
    }
}
