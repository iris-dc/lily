import Foundation
import Testing
@testable import lily

/// What the mock inbox files from the coaches world, as the backend tells it: a request that reached its start
/// unanswered to both of its sides, and to the side that did not act a waiting request taken back (a
/// withdrawal, never a cancelled session), a proposed time taken back and a pack request taken back. The caller's inbox holds the notices written for the caller,
/// each once; what the caller did is the other person's to read.
@MainActor
struct MockCoachingNoticesTests {
    private typealias Fixtures = MockCoachFixtures

    private func makeInbox(over world: MockCoachWorld) -> MockInboxRepository {
        let clock = world.clock
        let groups = MockGroupRepository(identity: world.identity, logger: world.logger, now: { clock.now })
        let tournaments = MockTournamentRepository(groups: groups,
                                                   identity: world.identity,
                                                   logger: world.logger,
                                                   now: { clock.now })
        let events = MockEventRepository(now: clock.now, identity: world.identity, logger: world.logger)
        events.rooms = groups
        return MockInboxRepository(groups: groups,
                                   tournaments: tournaments,
                                   events: events,
                                   identity: world.identity,
                                   logger: world.logger,
                                   coaching: world.mock,
                                   now: { clock.now })
    }

    /// The inbox's items about a session or a pack; this inbox carries no fixture of either.
    private func coachingNotices(in inbox: MockInboxRepository) async throws -> [InboxItem] {
        try await inbox.page(before: nil, limit: 100).items.filter { $0.booking != nil || $0.pack != nil }
    }

    /// Every notice the world has earned by its clock, whoever it is for.
    private func earned(by world: MockCoachWorld) -> [MockCoachingNotice] {
        MockCoachingNotices(bookings: Array(world.mock.storedBookings.values),
                            packs: Array(world.mock.storedPacks.values),
                            endedProposals: world.mock.endedProposals,
                            withdrawnAt: world.mock.withdrawnAt)
            .earned(at: world.clock.now)
    }

    @Test func aRunStartsWithNothingToFile() async throws {
        let world = MockCoachWorld(callerIsCoach: true)
        let inbox = makeInbox(over: world)

        let filed = try await coachingNotices(in: inbox)
        #expect(filed.isEmpty && earned(by: world).isEmpty, "nothing has lapsed and nobody took anything back")
    }

    /// The caller's request to Marta and Piotr's to the caller wait for the same Tuesday evening. From that
    /// second each is told to its two sides; the caller's inbox takes the caller's copy of each, once.
    @Test func aRequestThatReachesItsStartUnansweredIsToldToBothSidesAndFiledOnceForTheCaller() async throws {
        let world = MockCoachWorld(callerIsCoach: true)
        let inbox = makeInbox(over: world)
        let own = try #require(world.mock.storedBookings[Fixtures.callerPendingBookingID])
        let piotrs = try #require(world.mock.storedBookings[Fixtures.piotrRequestID])
        try #require(own.startsAt == piotrs.startsAt, "the premise: both start at the same hour")

        world.clock.now = own.startsAt - 1
        let early = try await coachingNotices(in: inbox)
        #expect(early.isEmpty && earned(by: world).isEmpty, "to its last second a request waits")

        world.clock.now = own.startsAt
        let told = earned(by: world)
        #expect(told.count == 4 && told.allSatisfy { $0.kind == .bookingExpired && $0.at == own.startsAt })
        #expect(told.map { $0.booking?.bookingId } == [own.id, own.id, piotrs.id, piotrs.id])
        #expect(told.map { $0.booking?.recipientRole } == [.booker, .coach, .booker, .coach], "each side its own copy")
        #expect(told.map { $0.recipientID } == [Fixtures.callerMarker, own.coachId, piotrs.bookerId, Fixtures.callerMarker])

        let filed = try await coachingNotices(in: inbox)
        #expect(filed.map { $0.kind } == [.bookingExpired, .bookingExpired] && filed.allSatisfy { $0.isVisible })
        #expect(filed.map { $0.booking?.bookingId } == [own.id, piotrs.id])
        #expect(filed.map { $0.booking?.recipientRole } == [.booker, .coach], "the caller's side of each")
        #expect(filed.allSatisfy { $0.createdAt == own.startsAt }, "told at the start")
        let mine = try #require(filed.first?.caption)
        #expect(mine.contains("Your request") && mine.contains(own.coachName), "\(mine)")
        let clients = try #require(filed.last?.caption)
        #expect(clients.contains(piotrs.bookerName) && !clients.contains("Your"), "\(clients)")

        let page = try await inbox.page(before: nil, limit: 100)
        let ids = page.items.map { $0.id }
        #expect(ids == ids.sorted() && Array(page.items.suffix(2)) == filed, "after every fixture, in the order filed")
        #expect(world.logger.count(in: .inbox, at: .info, mentioning: "booking_expired notice", "filed") == 2)

        world.clock.advance(by: .day)
        let again = try await coachingNotices(in: inbox)
        #expect(again == filed, "once, however often the inbox is read")
    }

    /// A lapse between two other people is told to them and never to the caller: a week on, every waiting
    /// request of the world has lapsed, and the caller's inbox holds the three the caller is a side of.
    @Test func aLapseBetweenTwoOtherPeopleIsNotTheCallers() async throws {
        let world = MockCoachWorld(callerIsCoach: true)
        let inbox = makeInbox(over: world)
        let waiting = world.mock.storedBookings.values.filter { $0.status == .pending }
        let callers = waiting.filter { $0.role(of: Fixtures.callerMarker) != nil }
        try #require(waiting.count > callers.count && !callers.isEmpty, "the premise: someone else's request waits too")

        world.clock.advance(by: 14 * .day)
        #expect(earned(by: world).count == 2 * waiting.count, "each lapse is told to its two sides")
        let filed = try await coachingNotices(in: inbox)
        #expect(filed.count == callers.count && filed.allSatisfy { $0.kind == .bookingExpired })
        #expect(Set(filed.compactMap { $0.booking?.bookingId }) == Set(callers.map { $0.id }))
        let stamps = filed.map { $0.createdAt }
        #expect(stamps == stamps.sorted(), "ids follow time")
    }

    /// What the caller takes back is told to the coach it was asked of, whose inbox no run shows.
    @Test func whatTheCallerTookBackIsTheOtherPersonsToRead() async throws {
        let world = MockCoachWorld(callerIsCoach: true)
        let inbox = makeInbox(over: world)

        _ = try await world.mock.cancel(coachID: Fixtures.aylinID, id: Fixtures.callerPendingPackID)
        _ = try await world.mock.cancel(id: Fixtures.callerPendingBookingID)

        let theirs = earned(by: world)
        #expect(theirs.map { $0.kind } == [.bookingWithdrawn, .packCancelled], "a withdrawal, no cancelled session")
        #expect(theirs.map { $0.recipientID } == [Fixtures.martaID, Fixtures.aylinID], "the coach each was asked of")
        #expect(theirs.first?.booking?.cancelledBy == .booker && theirs.first?.booking?.recipientRole == .coach)
        #expect(theirs.last?.pack?.recipientRole == .coach && theirs.last?.pack?.packId == Fixtures.callerPendingPackID)
        let filed = try await coachingNotices(in: inbox)
        #expect(filed.isEmpty, "the caller's inbox holds nothing of what the caller did")
    }

    /// What the other person took back, as their own device would have left it in the world, is filed for the
    /// caller: Piotr's waiting request and his pack request, and the time Felix had proposed. A confirmed
    /// session called off, which the backend always told, is not read off the world.
    @Test func whatTheOtherPersonTookBackIsFiledForTheCallerOnce() async throws {
        let world = MockCoachWorld(callerIsCoach: true)
        let inbox = makeInbox(over: world)
        let (mock, now) = (world.mock, world.clock.now)
        let piotrs = try #require(mock.storedBookings[Fixtures.piotrRequestID])
        let pack = try #require(mock.storedPacks[Fixtures.piotrPackRequestID])
        let felixs = try #require(mock.storedBookings[Fixtures.felixSessionID])
        let proposal = try #require(felixs.proposal)
        let mias = try #require(mock.storedBookings[Fixtures.miaSessionID])
        mock.storedBookings[piotrs.id] = piotrs.cancelling(by: .booker)
        mock.withdrawnAt[piotrs.id] = now
        mock.storedPacks[pack.id] = pack.cancelling(at: now)
        mock.storedBookings[felixs.id] = felixs.droppingProposal()
        mock.endedProposals[felixs.id] = [taken(back: proposal, of: felixs, by: .booker, at: now)]
        mock.storedBookings[mias.id] = mias.cancelling(by: .booker)

        let filed = try await coachingNotices(in: inbox)
        #expect(Set(filed.map { $0.kind }) == [.bookingWithdrawn, .bookingTimeWithdrawn, .packCancelled] && filed.count == 3)
        #expect(filed.allSatisfy { $0.isVisible && $0.createdAt >= now })
        let takenBackRequest = try #require(filed.first { $0.kind == .bookingWithdrawn })
        #expect(takenBackRequest.booking?.bookingId == piotrs.id && takenBackRequest.booking?.cancelledBy == .booker)
        #expect(takenBackRequest.booking?.recipientRole == .coach)
        let told = try #require(takenBackRequest.caption)
        #expect(told.contains(piotrs.bookerName) && told.contains("withdraws") && !told.contains("cancel"), "\(told)")
        #expect(world.logger.count(in: .inbox, at: .info, mentioning: "booking_withdrawn notice", "filed") == 1)
        let takenBack = try #require(filed.first { $0.kind == .bookingTimeWithdrawn })
        #expect(takenBack.booking?.bookingId == felixs.id && takenBack.booking?.recipientRole == .coach)
        #expect(takenBack.booking?.startsAt == felixs.startsAt && takenBack.booking?.proposedStartsAt == proposal.startsAt)
        #expect(takenBack.caption?.contains("keeps its time") == true)
        let withdrawn = try #require(filed.first { $0.kind == .packCancelled })
        #expect(withdrawn.pack?.packId == pack.id && withdrawn.pack?.recipientRole == .coach)
        #expect(withdrawn.pack?.closedBy == nil && withdrawn.caption?.contains(pack.bookerName) == true)
        #expect(withdrawn.caption?.contains("withdraws") == true)
        #expect(!filed.contains { $0.booking?.bookingId == mias.id }, "a confirmed session called off is the fixtures' to tell")

        let again = try await coachingNotices(in: inbox)
        #expect(again == filed, "each once")
    }

    /// A proposed time taken back is told to the side that was asked, whichever proposed; one that was turned
    /// down or taken, and one taken back by a side this build cannot name, files nothing here.
    @Test func aTimeTakenBackIsToldToTheSideThatWasAsked() throws {
        let world = MockCoachWorld(callerIsCoach: true)
        let session = try #require(world.mock.storedBookings[Fixtures.felixSessionID])
        let proposal = try #require(session.proposal)
        let kept = session.droppingProposal()
        let now = world.clock.now
        func told(_ event: BookingEvent, by side: BookingRole) -> [MockCoachingNotice] {
            let ended = taken(back: proposal, of: session, by: side, at: now, as: event)
            return MockCoachingNotices(bookings: [kept], packs: [], endedProposals: [kept.id: [ended]], withdrawnAt: [:])
                .earned(at: now)
        }

        let toCoach = told(.timeWithdrawn, by: .booker)
        #expect(toCoach.map { $0.recipientID } == [session.coachId] && toCoach.first?.booking?.recipientRole == .coach)
        #expect(toCoach.first?.kind == .bookingTimeWithdrawn && toCoach.first?.at == now)
        let toBooker = told(.timeWithdrawn, by: .coach)
        #expect(toBooker.map { $0.recipientID } == [session.bookerId] && toBooker.first?.booking?.recipientRole == .booker)
        #expect(toBooker.first?.booking?.proposedStartsAt == proposal.startsAt)
        #expect(told(.timeWithdrawn, by: .unknown("operator")).isEmpty && told(.timeDeclined, by: .coach).isEmpty)
        #expect(told(.timeAccepted, by: .coach).isEmpty)
    }

    /// A proposed time of `booking` that no longer waits, as the world keeps one: taken back unless a test
    /// says what else became of it.
    private func taken(back proposal: BookingProposal,
                       of booking: Booking,
                       by side: BookingRole,
                       at moment: Date,
                       as event: BookingEvent = .timeWithdrawn) -> EndedProposal {
        EndedProposal(proposal: proposal,
                      replacedStartsAt: booking.startsAt,
                      event: event,
                      by: side,
                      at: moment,
                      confirmedARequest: false)
    }
}
