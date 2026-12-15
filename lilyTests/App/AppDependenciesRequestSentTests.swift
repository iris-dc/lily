import Foundation
import SwiftUI
import Testing
@testable import lily

/// A request sent through the composition root, on the mock world: once its sheet has gone the caller lands on
/// My sessions, where it waits. And "Say hello": the schedule page is given the way to write to a coach, and
/// what is written from a request that was sent stands in the conversation with its coach and moves that
/// conversation in the caller's chats.
@MainActor
struct AppDependenciesRequestSentTests {
    /// The schedule page as the composition root wires it: a start chosen on the mock coach's grid and asked for
    /// lands the caller on the tab's root with My sessions showing, the request waiting there and its time held.
    @Test func aRequestFromTheSchedulePageLandsOnMySessions() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myBookings.loadIfStale()
        let lena = try await dependencies.coachRepository.coach(id: MockCoachFixtures.lenaID)
        let schedule = dependencies.makeCoachScheduleViewModel(for: CoachScheduleDestination(coach: lena))
        dependencies.navigation.coachesPath.append(CoachDestination(coach: lena))
        dependencies.navigation.coachesPath.append(CoachScheduleDestination(coach: lena))

        schedule.showNextWeek()
        await schedule.load()
        let start = try #require(Self.firstFreeStart(in: schedule))
        schedule.select(.free(startsAt: start))
        schedule.beginRequest()
        await schedule.submitRequest()
        schedule.finishRequest()
        #expect(!dependencies.navigation.coachesPath.isEmpty, "nothing is replaced under a sheet that is leaving")
        schedule.requestSheetGone()
        await settle { dependencies.navigation.coachesPath.isEmpty }
        #expect(dependencies.navigation.selectedTab == .coaches && dependencies.navigation.coachesSegment == .mySessions)
        let sessions = dependencies.makeMySessionsViewModel()
        let request = try #require(sessions.agenda.waiting.first { $0.coachId == lena.id })
        #expect(request.startsAt == start && sessions.state == .content)
        // The page that sent the request is being left and reads nothing more; opened again, it shows the hold.
        let reopened = dependencies.makeCoachScheduleViewModel(for: CoachScheduleDestination(coach: lena))
        reopened.showNextWeek()
        await reopened.load()
        #expect(Self.firstFreeStart(in: reopened) != start, "the request holds its time on the grid")

        await sessions.cancel(request)
        #expect(sessions.agenda.waiting.allSatisfy { $0.coachId != lena.id }, "a withdrawn request no longer waits")
        #expect(sessions.agenda.calledOff.contains { $0.id == request.id && $0.status == .cancelled })
    }

    /// The first start of the week on screen that can be asked for.
    private static func firstFreeStart(in schedule: CoachScheduleViewModel) -> Date? {
        guard case .grid(let grid) = schedule.state else { return nil }
        for day in grid.days.indices {
            for row in grid.rows {
                if case .free(let start) = grid.cell(day: day, row: row) { return start }
            }
        }
        return nil
    }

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
