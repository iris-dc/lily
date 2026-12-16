import SwiftUI
import Testing
@testable import lily

/// Session packs on the booking side through the composition root, on the mock world: "My packs" lists what the
/// caller holds and leads on to the schedule, which takes a session from the pack; "Get a pack" asks for one and
/// lands on My sessions; a request is taken back after its question; what a pack has left follows the sessions
/// written from this device; and the ids of requests still to settle live with the session's snapshots.
@MainActor
struct AppDependenciesPlayerPackTests {
    private let activeID = MockCoachFixtures.callerActivePackID
    private let pendingID = MockCoachFixtures.callerPendingPackID

    /// The approved pack with Marta stands first with two of five left, the request with Aylin after it; "Book
    /// a session" puts Marta's schedule on the Coaches path, opened on the pack's offer.
    @Test func myPacksListsTheCallersPacksAndBooksFromTheApprovedOne() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let myPacks = dependencies.makeMyPacksViewModel()
        #expect(myPacks.paneState(over: .empty) == .loading)

        await myPacks.load()

        let listings = myPacks.listings
        #expect(listings.map { $0.id } == [activeID, pendingID] && myPacks.paneState(over: .empty) == .content)
        let active = try #require(listings.first)
        #expect(active.coachName == "Marta Kowalska" && active.countLine == "2 of 5 left" && active.offersBooking)
        let waiting = try #require(listings.last)
        #expect(waiting.isWaiting && waiting.waitingLine == "Waiting for Aylin" && waiting.offersWithdraw)

        await myPacks.book(active.pack)

        let marta = try #require(dependencies.coachCache.coach(id: MockCoachFixtures.martaID))
        let schedule = CoachScheduleDestination(coach: marta, offerID: MockCoachFixtures.martaPrivateLessonID)
        #expect(dependencies.navigation.coachesPath == NavigationPath([schedule]) && dependencies.errorCenter.current == nil)
    }

    /// The schedule a pack's card opens stands on the pack's offer and takes its sessions from the pack.
    @Test func theScheduleOpenedFromAPackTakesItsSessionsFromThePack() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let marta = try await dependencies.coachRepository.coach(id: MockCoachFixtures.martaID)
        let junior = CoachScheduleDestination(coach: marta, offerID: MockCoachFixtures.martaJuniorLessonID)
        #expect(dependencies.makeCoachScheduleViewModel(for: junior).offer?.id == MockCoachFixtures.martaJuniorLessonID)

        let lesson = CoachScheduleDestination(coach: marta, offerID: MockCoachFixtures.martaPrivateLessonID)
        let schedule = dependencies.makeCoachScheduleViewModel(for: lesson)
        await schedule.load()

        #expect(schedule.offer?.id == MockCoachFixtures.martaPrivateLessonID)
        #expect(schedule.bookablePack?.id == activeID && schedule.bookablePack?.remaining == 2)
    }

    /// "Get a pack" for Marta's pack of ten, raised on the tab's sheet: the request waits, Done on "Request sent"
    /// lands the caller on My sessions at the tab's root, under the sheet, which is then all that leaves, and
    /// the request stands under "My packs", the newest of the ones that wait.
    @Test func aPackAskedForOnACoachsPageWaitsUnderMyPacks() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let marta = try await dependencies.coachRepository.coach(id: MockCoachFixtures.martaID)
        let lesson = try #require(marta.offer(id: MockCoachFixtures.martaPrivateLessonID))
        let ten = try #require(lesson.listedPacks.last)
        dependencies.navigation.pushOnCoaches(CoachDestination(coach: marta))
        let sheet = dependencies.makePackRequestViewModel(coach: marta, offer: lesson, pack: ten)
        #expect(ten.sessions == 10 && sheet.savingText != nil && !sheet.isOutdated(by: marta))
        let host = dependencies.packSheet
        #expect(host.raise(sheet) && host.presented === sheet, "the request stands on the tab's sheet")

        await sheet.submit()
        let sent = try #require(sheet.sent)
        #expect(sent.status == .pending && sent.sessions == 10 && dependencies.errorCenter.current == nil)
        #expect(host.sent == sent && !dependencies.navigation.coachesPath.isEmpty, "the sheet says so over the coach's page")

        let navigation = dependencies.navigation
        let stack = navigation.coachesStack
        host.finish()
        #expect(navigation.coachesPath.isEmpty && navigation.coachesStack == stack + 1,
                "the stack the pack was asked on is replaced under the sheet")
        #expect(host.presented != nil && navigation.coachesLandedFor == .pack(id: sent.id), "My sessions is asked to show it")
        await settleOnScreen { host.presented == nil }
        #expect(host.sent == sent, "then the sheet leaves over it, still saying what it said")
        #expect(navigation.selectedTab == .coaches && navigation.coachesSegment == .mySessions)
        host.sheetGone()

        let myPacks = dependencies.makeMyPacksViewModel()
        await myPacks.load()
        #expect(myPacks.listings.map { $0.id } == [activeID, sent.id, pendingID])
    }

    /// A notice tapped while "Get a pack" stands: the sheet goes down with the shell's sheets for the notice's
    /// page, and nobody is led to My packs.
    @Test func aNoticeTappedWhileGetAPackStandsLowersIt() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myBookings.loadIfStale()
        let marta = try await dependencies.coachRepository.coach(id: MockCoachFixtures.martaID)
        let lesson = try #require(marta.offer(id: MockCoachFixtures.martaPrivateLessonID))
        let ten = try #require(lesson.listedPacks.last)
        dependencies.navigation.pushOnCoaches(CoachDestination(coach: marta))
        let host = dependencies.packSheet
        host.raise(dependencies.makePackRequestViewModel(coach: marta, offer: lesson, pack: ten))

        await dependencies.bookingNotices.open(for: .booker,
                                               bookingID: MockCoachFixtures.callerPendingBookingID,
                                               from: "a notification")

        #expect(host.presented == nil, "the sheet yields to the session's page")
        #expect(dependencies.navigation.coachesSegment == .mySessions && dependencies.navigation.coachesPath.count == 1)
    }

    /// The request that waits for Aylin is taken back after the question and leaves the section.
    @Test func aRequestIsWithdrawnAfterTheQuestion() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let myPacks = dependencies.makeMyPacksViewModel()
        await myPacks.load()
        let waiting = try #require(dependencies.myPacks.pack(id: pendingID))

        myPacks.askToWithdraw(waiting)
        let question = try #require(myPacks.question)
        #expect(question == .withdraw(waiting) && dependencies.myPacks.pack(id: pendingID)?.status == .pending)

        await myPacks.confirm(question)

        #expect(myPacks.listings.map { $0.id } == [activeID] && dependencies.myPacks.pack(id: pendingID)?.status == .cancelled)
        #expect(dependencies.errorCenter.current == nil)
    }

    /// What a pack has left follows a session booked from it, and that session cancelled, at once and before
    /// any read: the card under "My packs" and the schedule, whose bar and sheet say the count, read the
    /// caller's packs, where the booking writer moved it.
    @Test func whatAPackHasLeftFollowsABookingAndACancelAtOnce() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let myPacks = dependencies.makeMyPacksViewModel()
        await myPacks.load()
        let marta = try await dependencies.coachRepository.coach(id: MockCoachFixtures.martaID)
        let lesson = try #require(marta.offer(id: MockCoachFixtures.martaPrivateLessonID))
        let schedule = dependencies.makeCoachScheduleViewModel(for: CoachScheduleDestination(coach: marta, offerID: lesson.id))
        await schedule.load()
        #expect(myPacks.listings.first?.countLine == "2 of 5 left" && schedule.bookablePack?.remaining == 2)
        let slots = try await dependencies.coachRepository.slots(coachID: marta.id,
                                                                 offerID: lesson.id,
                                                                 from: CalendarDay(.now, in: marta.zone),
                                                                 days: 14)
        let start = try #require(slots.slots.first { $0.free }?.startsAt)

        let request = BookingRequest(coachID: marta.id, offer: lesson, startsAt: start, packID: activeID)
        let booking = try #require(await dependencies.bookingWriter.request(request))

        #expect(booking.packId == activeID && myPacks.listings.first?.countLine == "1 of 5 left")
        #expect(schedule.bookablePack?.remaining == 1, "the next request's bar and sheet say one fewer")

        await dependencies.makeMySessionsViewModel().cancel(booking)

        #expect(myPacks.listings.first?.countLine == "2 of 5 left" && schedule.bookablePack?.remaining == 2)
        #expect(dependencies.errorCenter.current == nil)
    }

    /// The ids of pack requests still to settle are kept with the session's snapshots, which a mock run does
    /// not have: each sheet of a walk of the mock world asks under an id of its own.
    @Test func thePackRequestIdsLiveWithTheSessionsSnapshots() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let marta = try await dependencies.coachRepository.coach(id: MockCoachFixtures.martaID)
        let lesson = try #require(marta.offer(id: MockCoachFixtures.martaPrivateLessonID))
        let ten = try #require(lesson.listedPacks.last)
        #expect(dependencies.packRequests is SnapshotPackRequestLedger && dependencies.listSnapshots is NoOpListSnapshotStore)

        let first = dependencies.makePackRequestViewModel(coach: marta, offer: lesson, pack: ten)
        let second = dependencies.makePackRequestViewModel(coach: marta, offer: lesson, pack: ten)

        #expect(first.request.clientPackId != second.request.clientPackId)
    }
}
