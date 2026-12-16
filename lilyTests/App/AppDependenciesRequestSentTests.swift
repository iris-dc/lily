import Foundation
import SwiftUI
import Testing
@testable import lily

/// A request sent through the composition root, on the mock world: the caller lands on My sessions, where it
/// waits, under the sheet that says it was sent. And "Say hello": the schedule page is given the way to write to a coach, and
/// what is written from a request that was sent stands in the conversation with its coach and moves that
/// conversation in the caller's chats.
@MainActor
struct AppDependenciesRequestSentTests {
    /// The schedule page as the composition root wires it: a start chosen on the mock coach's grid and asked for
    /// raises the tab's one request sheet, and Done on "Request sent" lands the caller on the tab's root with My
    /// sessions showing, under the sheet, which is then all that leaves: the request waits there, its time held.
    @Test func aRequestFromTheSchedulePageLandsOnMySessions() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let schedule = try await Self.beginRequest(in: dependencies)
        let lena = schedule.coach
        let start = try #require(schedule.selectedStart)
        let sheet = dependencies.requestSheet
        #expect(sheet.presented?.form === schedule, "the page's request stands on the tab's sheet")
        await schedule.submitRequest()
        #expect(sheet.sent != nil && !dependencies.navigation.coachesPath.isEmpty, "the sheet says so over the page")
        let asked = try #require(sheet.sent?.booking.id)
        let stack = dependencies.navigation.coachesStack
        sheet.finish()
        #expect(dependencies.navigation.coachesPath.isEmpty && dependencies.navigation.coachesStack == stack + 1,
                "the stack the request was made on is replaced under the sheet")
        #expect(sheet.presented != nil, "which stays for the frame that draws the landing")
        #expect(dependencies.navigation.coachesLandedFor == .session(id: asked), "My sessions is asked to show the request")
        await settleOnScreen { sheet.presented == nil }
        #expect(sheet.sent != nil, "then the sheet leaves over it, still saying what it said")
        #expect(dependencies.navigation.selectedTab == .coaches && dependencies.navigation.coachesSegment == .mySessions)
        sheet.sheetGone()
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

    /// Left alone, the sheet has the caller led on under it once it stands whole: the landing that lowers
    /// no sheet, its own least of all.
    @Test func theCallerIsLedOnUnderASheetThatStays() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let schedule = try await Self.beginRequest(in: dependencies)
        let sheet = dependencies.requestSheet
        await schedule.submitRequest()
        let asked = try #require(sheet.sent?.booking.id)

        await settleOnScreen { dependencies.navigation.coachesPath.isEmpty }

        #expect(sheet.presented?.form === schedule && sheet.sent != nil, "the sheet stands over My sessions")
        #expect(dependencies.navigation.coachesSegment == .mySessions)
        #expect(dependencies.navigation.coachesLandedFor == .session(id: asked))
    }

    /// A swipe before the sheet stood whole: once it has gone the caller lands as on any landing there, the
    /// sheets over the tabs yielding, and My sessions is asked to show the request.
    @Test func aSwipeBeforeTheSheetStoodWholeLandsOnceItHasGone() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let schedule = try await Self.beginRequest(in: dependencies)
        let sheet = dependencies.requestSheet
        await schedule.submitRequest()
        let asked = try #require(sheet.sent?.booking.id)
        dependencies.navigation.isProfilePresented = true

        sheet.dismissed()
        #expect(!dependencies.navigation.coachesPath.isEmpty, "nothing moves under a sheet that is leaving")
        sheet.sheetGone()
        await settle { dependencies.navigation.coachesPath.isEmpty }

        #expect(!dependencies.navigation.isProfilePresented, "a landing like any other")
        #expect(dependencies.navigation.coachesSegment == .mySessions)
        #expect(dependencies.navigation.coachesLandedFor == .session(id: asked))
    }

    /// A notice tapped while the request's sheet stands: the sheet goes down with the shell's sheets for the
    /// notice's page, and the form's request is kept by the page it was filled on.
    @Test func aNoticeTappedWhileTheRequestsSheetStandsLowersIt() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let schedule = try await Self.beginRequest(in: dependencies)
        let sheet = dependencies.requestSheet
        let asked = try #require(sheet.presented?.id)

        await dependencies.bookingNotices.open(for: .booker,
                                               bookingID: MockCoachFixtures.callerPendingBookingID,
                                               from: "a notification")

        #expect(sheet.presented == nil && schedule.request == nil, "the sheet yields to the session's page")
        #expect(dependencies.navigation.coachesSegment == .mySessions && dependencies.navigation.coachesPath.count == 1)
        schedule.beginRequest()
        #expect(sheet.presented?.id == asked, "the request it held is taken up again")
    }

    /// Lena Fischer's schedule pushed on the Coaches stack as the app pushes it, the first free start of the
    /// coming week chosen and its request begun.
    private static func beginRequest(in dependencies: AppDependencies) async throws -> CoachScheduleViewModel {
        await dependencies.myBookings.loadIfStale()
        let lena = try await dependencies.coachRepository.coach(id: MockCoachFixtures.lenaID)
        let schedule = dependencies.makeCoachScheduleViewModel(for: CoachScheduleDestination(coach: lena))
        dependencies.navigation.coachesPath.append(CoachDestination(coach: lena))
        dependencies.navigation.coachesPath.append(CoachScheduleDestination(coach: lena))
        schedule.showNextWeek()
        await schedule.load()
        let start = try #require(firstFreeStart(in: schedule))
        schedule.select(.free(startsAt: start))
        schedule.beginRequest()
        return schedule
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
