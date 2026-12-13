import Foundation
import Testing
@testable import lily

/// Sessions and packs in the mock, by the contact plan's 4.1 and 4.2: what a pack has used is counted from its
/// bookings, a session is taken from a pack only while it is the caller's, approved and has one left, a pack
/// refuses a session in the backend's order, and two requests cannot both take the last one.
@MainActor
struct MockPackSessionTests {
    private let world = MockCoachWorld()
    private var mock: MockCoachRepository { world.mock }
    private let marta = MockCoachFixtures.martaID
    private let aylin = MockCoachFixtures.aylinID
    private let activeID = MockCoachFixtures.callerActivePackID
    private let pendingID = MockCoachFixtures.callerPendingPackID
    private var caller: String { TestFixtures.user.id }

    private func active() async throws -> SessionPack {
        try await mock.pack(coachID: marta, id: activeID)
    }

    /// A session asked from the pack is a booking like any other, which says where it came from, and one fewer
    /// is left at once: a request counts while it waits.
    @Test func aSessionTakenFromThePackIsOneFewerLeft() async throws {
        let request = world.martaPackSession("2026-12-07", "16:00")
        let booking = try await mock.request(request)

        #expect(booking.status == .pending && booking.packId == activeID && booking.packSessions == 5)
        #expect(booking.offer.id == MockCoachFixtures.martaPrivateLessonID && booking.id == request.clientBookingId)
        let pack = try await active()
        #expect(pack.used == 4 && pack.remaining == 1 && pack.canBook)
        #expect(try await world.isFreeAtMarta("2026-12-07", "16:00") == false, "it holds its time as any request")
        #expect(try await mock.request(request) == booking, "a repeat answers the stored booking")
        #expect(try await active().used == 4, "and takes no second session")
    }

    /// A session declined, cancelled or expired is back in the pack at once; a confirmed one counts whenever it is.
    @Test func aSessionThatDoesNotStandIsBackInThePack() async throws {
        #expect(try await active().used == 3, "the two finished lessons and the confirmed one")

        _ = try await mock.cancel(id: MockCoachFixtures.callerNewTimeBookingID)
        let afterCancel = try await active()
        #expect(afterCancel.used == 2 && afterCancel.remaining == 3, "a cancelled session is back at once")

        let waiting = try await mock.request(world.martaPackSession("2026-12-07", "16:00"))
        #expect(try await active().used == 3)
        world.clock.now = waiting.startsAt
        let expired = try await mock.booking(id: waiting.id)
        #expect(expired.status == .expired && expired.packId == activeID)
        #expect(try await active().used == 2, "a request whose start passed unanswered no longer counts")

        world.clock.now += 400 * .day
        #expect(try await active().used == 2, "a confirmed session counts however long ago it was")
    }

    /// On the coach's side too: a session the coach cancels before its start is back in the client's pack.
    @Test func aSessionTheCoachCancelsIsBackInTheClientsPack() async throws {
        let coaching = MockCoachWorld(callerIsCoach: true)
        let (mock, mia) = (coaching.mock, MockCoachFixtures.miaPackID)
        let before = try await mock.pack(coachID: caller, id: mia)
        #expect(before.used == 1 && before.remaining == 4)

        _ = try await mock.cancel(id: MockCoachFixtures.miaSessionID)
        let after = try await mock.pack(coachID: caller, id: mia)
        #expect(after.used == 0 && after.remaining == 5 && after.status == .active)
        #expect(try await mock.packs(as: .coach).map(\.used) == [0, 0], "Piotr's request and Mia's pack")
    }

    /// Like the backend: the pack is the caller's with this coach, or it is not found; then it must run; then
    /// it must be of this offer, or there is none for it; then a session must be left.
    @Test func aSessionIsTakenOnlyFromTheCallersApprovedPackOfThatOffer() async throws {
        var unknown = world.martaRequest("2026-12-07", "16:00")
        unknown.packID = "no-such-pack"
        let (sunday, monday) = (CoachTime.instant("2026-12-13", "08:00"), CoachTime.instant("2026-12-07", "18:00"))
        var otherCoach = world.request(of: aylin, offerID: MockCoachFixtures.aylinRunningFormID, at: sunday)
        otherCoach.packID = activeID
        var otherOffer = world.request(of: marta, offerID: MockCoachFixtures.martaExtendedSessionID, at: monday)
        otherOffer.packID = activeID
        mock.storedPacks["theirs"] = SessionPack.fixture(id: "theirs", coach: .fixture(id: marta), bookerId: "u-piotr")
            .approving(at: MockCoachWorld.start)
        var theirs = world.martaRequest("2026-12-07", "16:00")
        theirs.packID = "theirs"

        for request in [unknown, otherCoach, otherOffer, theirs] {
            await #expect(throws: AppError.packNotFound, "\(request.packID ?? "") of \(request.coachID)") {
                try await mock.request(request)
            }
        }
        var waiting = otherCoach
        waiting.packID = pendingID
        await #expect(throws: AppError.packNotActive, "a request that waits is no pack yet") { try await mock.request(waiting) }
        _ = try await mock.close(coachID: marta, id: activeID)
        await #expect(throws: AppError.packNotActive, "a closed pack takes no session") {
            try await mock.request(world.martaPackSession("2026-12-07", "16:00"))
        }
        await #expect(throws: AppError.packNotActive, "a pack that does not run is told so before its offer is looked at") {
            try await mock.request(otherOffer)
        }
        #expect(try await mock.bookings(as: .booker).count == 5, "nothing was booked")
    }

    /// A pack's sessions are of the length the pack was asked at. A request for another is told that the offer
    /// changed, after the pack's state and its offer and before a lost race is looked for.
    @Test func aSessionOfAnotherLengthThanThePacksIsRefusedAsAnOfferThatChanged() async throws {
        let coach = try #require(mock.storedCoaches[marta])
        let pack = try #require(mock.storedPacks[activeID])
        let lesson = try #require(coach.offer(id: pack.offer.id))
        let longer = CoachOffer(id: lesson.id, name: lesson.name, minutes: 90, price: lesson.price, packs: lesson.packs)
        let request = BookingRequest(coachID: marta,
                                     offer: longer,
                                     startsAt: CoachTime.instant("2026-12-07", "16:00"),
                                     packID: activeID)
        let read = await mock.packVersionRead(for: request)
        mock.noteSessionTaken(from: pack)

        #expect(throws: AppError.offerChanged) { try mock.claimedPack(for: request, of: coach, readAt: read) }
        let asRead = world.martaPackSession("2026-12-07", "16:00")
        #expect(throws: AppError.tryAgain, "the length it has: only the race is lost") {
            try mock.claimedPack(for: asRead, of: coach, readAt: read)
        }
    }

    /// The pack is judged after the coach, the offer and the caller, and before the start: a start that is taken
    /// does not hide a pack with nothing left, and a session paid for by itself is not held to the pack.
    @Test func aPackWithNothingLeftTakesNoSession() async throws {
        _ = try await mock.request(world.martaPackSession("2026-12-07", "16:00"))
        _ = try await mock.request(world.martaPackSession("2026-12-07", "18:00"))
        #expect(try await active().remaining == 0)

        await #expect(throws: AppError.packExhausted) { try await mock.request(world.martaPackSession("2026-12-07", "19:00")) }
        await #expect(throws: AppError.packExhausted, "before the start is looked at") {
            try await mock.request(world.martaPackSession("2026-12-07", "17:00"))
        }
        var noOffer = BookingRequest(coachID: marta, offerID: "no-offer", startsAt: CoachTime.instant("2026-12-07", "19:00"))
        noOffer.packID = activeID
        await #expect(throws: AppError.offerNotFound, "the offer is judged before the pack") { try await mock.request(noOffer) }
        let alone = try await mock.request(world.martaRequest("2026-12-07", "19:00"))
        #expect(alone.packId == nil && alone.packSessions == nil, "paid for by itself")
    }

    /// The pack is part of what was asked: the same id with another pack, or with none, is another request.
    @Test func theSameIdWithAnotherPackIsAReuse() async throws {
        let fromPack = world.martaPackSession("2026-12-07", "16:00")
        _ = try await mock.request(fromPack)
        var alone = fromPack
        alone.packID = nil

        await #expect(throws: AppError.bookingAlreadyRequested) { try await mock.request(alone) }
        let paid = world.martaRequest("2026-12-07", "18:00")
        _ = try await mock.request(paid)
        var later = paid
        later.packID = activeID
        await #expect(throws: AppError.bookingAlreadyRequested) { try await mock.request(later) }
        #expect(try await active().used == 4)
    }

    /// Two requests that read the pack with one session left cannot both take it: the backend writes a booking
    /// against the pack as it was read, so the second is told to try again, and then finds nothing left.
    @Test func twoRequestsRacingForTheLastSessionCannotBothTakeIt() async throws {
        _ = try await mock.request(world.martaPackSession("2026-12-07", "16:00"))
        #expect(try await active().remaining == 1)
        let (first, second) = (world.martaPackSession("2026-12-07", "18:00"), world.martaPackSession("2026-12-07", "19:00"))
        let repository = self.mock

        let racers = [first, second].map { request in Task { try await repository.request(request) } }
        var landed: [Booking] = []
        var refusals: [AppError] = []
        for racer in racers {
            switch await racer.result {
            case .success(let booking): landed.append(booking)
            case .failure(let error): refusals.append(AppError.wrapping(error))
            }
        }

        #expect(landed.count == 1 && refusals == [.tryAgain], "exactly one takes the last session")
        let loser = landed.first?.id == first.clientBookingId ? second : first
        await #expect(throws: AppError.packExhausted, "sent again, it finds nothing left") { try await mock.request(loser) }
        let pack = try await active()
        #expect(pack.used == 5 && pack.remaining == 0 && !pack.canBook)
        #expect(try await mock.bookings(as: .booker).filter { $0.packId == activeID }.count == 5)
    }

    /// A pack that was closed between a request's reading it and its writing is told so at once: the backend
    /// judges the row its refused write met, and only a pack that still runs is a race to send again.
    @Test func aCloseThatOvertakesARequestIsToldAtOnce() async throws {
        let request = world.martaPackSession("2026-12-07", "16:00")
        let coach = try #require(mock.storedCoaches[marta])
        let read = await mock.packVersionRead(for: request)
        _ = try await mock.close(coachID: marta, id: activeID)

        #expect(throws: AppError.packNotActive) { try mock.claimedPack(for: request, of: coach, readAt: read) }
        await #expect(throws: AppError.packNotActive) { try await mock.request(request) }
        let alone = world.martaRequest("2026-12-07", "16:00")
        #expect(await mock.packVersionRead(for: alone) == nil, "a session paid for by itself reads no pack")
        #expect(try mock.claimedPack(for: alone, of: coach, readAt: nil) == nil)
    }
}
