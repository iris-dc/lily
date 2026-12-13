import Foundation
import Testing
@testable import lily

/// The mock's pack rules are the contact plan's 4.2: who may ask, answer, withdraw and close, the request that
/// is asked once, the cap of waiting requests, the refusals in the backend's order, and how long what ended is
/// kept. On a held clock (`MockCoachWorld`). The day's cap, the pack that finished and the order of a list are
/// in `MockPackBackendRulesTests`.
@MainActor
struct MockPackRulesTests {
    private let world = MockCoachWorld()
    private var mock: MockCoachRepository { world.mock }
    private let marta = MockCoachFixtures.martaID
    private let aylin = MockCoachFixtures.aylinID
    private let lesson = MockCoachFixtures.martaPrivateLessonID
    private let activeID = MockCoachFixtures.callerActivePackID
    private let pendingID = MockCoachFixtures.callerPendingPackID
    private var caller: String { TestFixtures.user.id }

    /// The offer as someone saw it before it was given its length: the same offer, of ninety minutes.
    private func asSeenLonger(_ offer: CoachOffer) -> CoachOffer {
        CoachOffer(id: offer.id, name: offer.name, minutes: 90, price: offer.price, packs: offer.packs)
    }

    /// A request is pending, carries the offer and the pack as they stood, and leads the caller's list.
    @Test func aRequestIsPendingAndListedFirst() async throws {
        let request = world.packRequest(of: marta, offerID: lesson, sessions: 10)
        let pack = try await mock.request(request)

        #expect(pack.id == request.clientPackId && pack.status == .pending && pack.bookerId == caller && pack.coachId == marta)
        #expect(pack.coachName == "Marta Kowalska" && pack.offer == PackOffer(id: lesson, name: "Private lesson", minutes: 60))
        #expect(pack.sessions == 10 && pack.price == Price(amount: 400, currencyCode: "EUR"))
        #expect(pack.used == 0 && pack.remaining == 10)
        #expect(pack.createdAt == MockCoachWorld.start && pack.answeredAt == nil && pack.closedAt == nil)
        #expect(try await mock.packs(as: .booker).map(\.id) == [pack.id, pendingID, activeID], "newest first")
        #expect(try await mock.pack(coachID: marta, id: pack.id) == pack)
        #expect(world.logger.count(in: .coaches, at: .info, mentioning: "pack", "requested", pack.id, marta) == 1)
    }

    /// A repeat under the same id and details answers the stored pack; other details under that id are refused,
    /// the length of a session among them, and an id another person holds is refused the same way.
    @Test func aRepeatAnswersTheStoredPackAndAReuseIsRefused() async throws {
        let request = world.packRequest(of: marta, offerID: lesson, sessions: 10)
        let first = try await mock.request(request)
        world.clock.now += .hour

        #expect(try await mock.request(request) == first && mock.storedPacks.count == 3)
        #expect(world.logger.count(in: .coaches, at: .info, mentioning: "replayed", first.id) == 1)
        let other = world.packRequest(of: marta, offerID: lesson, sessions: 5, id: request.clientPackId)
        await #expect(throws: AppError.packIDReused) { try await mock.request(other) }
        let longer = asSeenLonger(request.offer)
        let retimed = PackRequest(coachID: marta, offer: longer, pack: request.pack, clientPackId: request.clientPackId)
        await #expect(throws: AppError.packIDReused, "the same id for sessions of another length") {
            try await mock.request(retimed)
        }

        let theirs = try #require(mock.storedPacks[activeID])
        mock.storedPacks["taken"] = .fixture(id: "taken", coach: .fixture(id: marta), bookerId: "u-piotr", pack: theirs.terms)
        let taken = world.packRequest(of: marta, offerID: lesson, id: "taken")
        await #expect(throws: AppError.packIDReused, "another person's id is a reuse like any other") {
            try await mock.request(taken)
        }
    }

    /// Like the backend: the caller, then the body, then the coach, the offer, the pack as the offer lists it
    /// now, for sessions of the length the person saw.
    @Test func aRequestIsRefusedForWhoOrWhatItNames() async throws {
        let listed = world.packRequest(of: marta, offerID: lesson)
        let unlisted = PackRequest(coachID: marta, offer: listed.offer, pack: .fixture(sessions: 7, euros: 250))
        let repriced = PackRequest(coachID: marta, offer: listed.offer, pack: .fixture(sessions: 5, euros: 200))
        let noPacks = world.packRequest(of: marta, offerID: MockCoachFixtures.martaExtendedSessionID)
        let retimed = PackRequest(coachID: marta, offer: asSeenLonger(listed.offer), pack: listed.pack)

        await #expect(throws: AppError.coachNotFound) {
            try await mock.request(PackRequest(coachID: "nobody", offer: listed.offer, pack: listed.pack))
        }
        await #expect(throws: AppError.offerNotFound) {
            try await mock.request(PackRequest(coachID: marta, offer: .fixture(id: "no-offer"), pack: listed.pack))
        }
        for request in [unlisted, repriced, noPacks, retimed] {
            let what = "\(request.pack.sessions) sessions of \(request.offer.minutes) minutes"
            await #expect(throws: AppError.offerChanged, "\(what)") { try await mock.request(request) }
        }
        let bodies: [OfferPack] = [.fixture(sessions: 1, euros: 40), .fixture(sessions: 21, euros: 800), .fixture(euros: 0)]
        for pack in bodies {
            await #expect(throws: AppError.bookingRequestFailed, "the body is judged before the coach is looked for") {
                try await mock.request(PackRequest(coachID: "nobody", offer: listed.offer, pack: pack))
            }
        }
        world.identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired, "a guest is refused before anything is read") {
            try await mock.request(PackRequest(coachID: "nobody", offer: listed.offer, pack: .fixture(sessions: 1, euros: 0)))
        }
        #expect(mock.storedPacks.count == 2, "nothing was stored")
    }

    /// A coach is asked by someone else, and a coach who paused is not found, as for a session.
    @Test func aPackIsNotAskedOfOneselfOrOfACoachWhoPaused() async throws {
        let coaching = MockCoachWorld(callerIsCoach: true)
        let own = coaching.packRequest(of: caller, offerID: MockCoachFixtures.callerLessonID)
        let unlisted = PackRequest(coachID: caller, offer: own.offer, pack: .fixture(sessions: 7, euros: 250))

        await #expect(throws: AppError.cannotBookSelf) { try await coaching.mock.request(own) }
        await #expect(throws: AppError.offerChanged, "the offer is judged before the caller") {
            try await coaching.mock.request(unlisted)
        }
        var draft = CoachDraft(coach: try #require(try await coaching.mock.coach()))
        draft.listed = false
        _ = try await coaching.mock.save(draft)
        await #expect(throws: AppError.coachNotFound) { try await coaching.mock.request(own) }
    }

    /// Three requests wait at most; a repeat of one that waits is still answered, and a withdrawal makes room.
    @Test func atMostThreeRequestsWaitAtOnce() async throws {
        let five = world.packRequest(of: marta, offerID: lesson, sessions: 5)
        let ten = world.packRequest(of: marta, offerID: lesson, sessions: 10)
        let running = world.packRequest(of: aylin, offerID: MockCoachFixtures.aylinRunningFormID)
        _ = try await mock.request(five)
        let third = try await mock.request(ten)

        await #expect(throws: AppError.tooManyPackRequests) { try await mock.request(running) }
        #expect(try await mock.request(ten) == third, "a repeat is never refused by the cap")

        _ = try await mock.cancel(coachID: marta, id: five.clientPackId)
        #expect(try await mock.request(running).status == .pending, "a withdrawn request no longer waits")
        #expect(AppConfig.Coaches.pendingPacksLimit == 3)
    }

    /// The coach alone answers a request, once; the repeat of an answer answers the pack again.
    @Test func theCoachAnswersARequestOnce() async throws {
        let coaching = MockCoachWorld(callerIsCoach: true)
        let (mock, piotr) = (coaching.mock, MockCoachFixtures.piotrPackRequestID)
        coaching.clock.now += .hour

        let approved = try await mock.approve(coachID: caller, id: piotr)
        #expect(approved.status == .active && approved.answeredAt == coaching.clock.now && approved.coachId == caller)
        #expect(approved.bookerName == "Piotr" && approved.used == 0 && approved.remaining == 5 && approved.canBook)
        coaching.clock.now += .hour
        #expect(try await mock.approve(coachID: caller, id: piotr) == approved, "a repeat answers it again")
        await #expect(throws: AppError.packNotPending) { try await mock.decline(coachID: caller, id: piotr) }
        await #expect(throws: AppError.notYourPack, "the person who asked withdraws") {
            try await mock.cancel(coachID: caller, id: piotr)
        }
        #expect(coaching.logger.count(in: .coaches, at: .info, mentioning: "pack", piotr, "approved") == 1)
    }

    @Test func aDeclinedRequestIsOverAndTheAnswerIsTheCoachsAlone() async throws {
        let coaching = MockCoachWorld(callerIsCoach: true)
        let (mock, piotr) = (coaching.mock, MockCoachFixtures.piotrPackRequestID)

        let declined = try await mock.decline(coachID: caller, id: piotr)
        #expect(declined.status == .declined && declined.answeredAt == MockCoachWorld.start)
        #expect(declined.endedAt == MockCoachWorld.start && !declined.canBook)
        #expect(try await mock.decline(coachID: caller, id: piotr) == declined)
        await #expect(throws: AppError.packNotPending) { try await mock.approve(coachID: caller, id: piotr) }
        await #expect(throws: AppError.packNotActive) { try await mock.close(coachID: caller, id: piotr) }

        await #expect(throws: AppError.notYourPack, "the caller asked Aylin: only she answers") {
            try await mock.approve(coachID: aylin, id: pendingID)
        }
        await #expect(throws: AppError.notYourPack) { try await mock.decline(coachID: aylin, id: pendingID) }
    }

    /// The person who asked withdraws a request that waits, once; an approved pack is closed, not withdrawn.
    @Test func theAskerWithdrawsARequestThatWaits() async throws {
        let withdrawn = try await mock.cancel(coachID: aylin, id: pendingID)

        #expect(withdrawn.status == .cancelled && withdrawn.closedAt == MockCoachWorld.start && withdrawn.answeredAt == nil)
        #expect(withdrawn.closedBy == nil && !withdrawn.canBook)
        #expect(try await mock.cancel(coachID: aylin, id: pendingID) == withdrawn, "a repeat answers it again")
        await #expect(throws: AppError.packNotPending) { try await mock.cancel(coachID: marta, id: activeID) }
        await #expect(throws: AppError.packNotActive) { try await mock.close(coachID: aylin, id: pendingID) }
        #expect(world.logger.count(in: .coaches, at: .info, mentioning: "pack", pendingID, "withdrawn") == 1)
    }

    /// Either side closes an approved pack, once; its sessions stay as they are and still count.
    @Test func eitherSideClosesAnApprovedPackAndItsSessionsStay() async throws {
        world.clock.now += .hour
        let closed = try await mock.close(coachID: marta, id: activeID)

        #expect(closed.status == .closed && closed.closedBy == .booker && closed.closedAt == world.clock.now)
        #expect(closed.used == 3 && closed.remaining == 2 && !closed.canBook)
        #expect(try await mock.close(coachID: marta, id: activeID) == closed, "a repeat answers it again")
        let sessions = try await mock.bookings(as: .booker).filter { $0.packId == activeID }
        #expect(sessions.count == 3 && sessions.allSatisfy { $0.status == .approved && $0.packSessions == 5 })

        let coaching = MockCoachWorld(callerIsCoach: true)
        let theirs = try await coaching.mock.close(coachID: caller, id: MockCoachFixtures.miaPackID)
        #expect(theirs.closedBy == .coach && theirs.used == 1 && theirs.bookerName == "Mia")
        let closedLines = coaching.logger.count(in: .coaches, at: .info, mentioning: "pack", theirs.id, "closed", "coach")
        #expect(closedLines == 1)
    }

    /// A pack is read and written by its two parties under its coach's path, and by nobody else.
    @Test func aPackIsItsTwoPartiesAlone() async throws {
        let theirs = SessionPack.fixture(id: "theirs", coach: .fixture(id: marta), bookerId: "u-piotr")
        mock.storedPacks["theirs"] = theirs.approving(at: MockCoachWorld.start)

        for id in ["theirs", "no-such-pack"] {
            await #expect(throws: AppError.packNotFound, "\(id)") { try await mock.pack(coachID: marta, id: id) }
            await #expect(throws: AppError.packNotFound, "\(id)") { try await mock.approve(coachID: marta, id: id) }
            await #expect(throws: AppError.packNotFound, "\(id)") { try await mock.cancel(coachID: marta, id: id) }
            await #expect(throws: AppError.packNotFound, "\(id)") { try await mock.close(coachID: marta, id: id) }
        }
        await #expect(throws: AppError.packNotFound, "the path's coach must be the pack's") {
            try await mock.close(coachID: aylin, id: activeID)
        }
        #expect(try await mock.packs(as: .booker).count == 2, "a stranger's pack is on no list of the caller's")

        world.identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired) { try await mock.packs(as: .booker) }
        await #expect(throws: AppError.sessionExpired) { try await mock.pack(coachID: marta, id: activeID) }
        await #expect(throws: AppError.sessionExpired) { try await mock.approve(coachID: marta, id: "no-such-pack") }
        await #expect(throws: AppError.sessionExpired) { try await mock.cancel(coachID: aylin, id: pendingID) }
        await #expect(throws: AppError.sessionExpired) { try await mock.close(coachID: marta, id: activeID) }
    }

    /// The lists hold every request that waits and every approved pack. A request declined or taken back is
    /// kept a week and a closed pack as far back as the bookings reach; from then on each is none, off the lists
    /// and not found by its id. The coach's side is for a coach alone.
    @Test func whatEndedIsKeptForItsTimeAndIsNoneAfterIt() async throws {
        _ = try await mock.cancel(coachID: aylin, id: pendingID)
        #expect(try await mock.packs(as: .booker).map(\.id) == [pendingID, activeID], "what just ended is still listed")
        await #expect(throws: AppError.coachNotFound) { try await mock.packs(as: .coach) }
        await #expect(throws: AppError.bookingsUnavailable) { try await mock.packs(as: .unknown("operator")) }

        world.clock.now += AppConfig.Coaches.requestRetention - 1
        #expect(try await mock.packs(as: .booker).map(\.id) == [pendingID, activeID], "the week's last moment")
        #expect(try await mock.pack(coachID: aylin, id: pendingID).status == .cancelled)
        world.clock.now += 1
        #expect(try await mock.packs(as: .booker).map(\.id) == [activeID], "an approved pack stays, however old")
        await #expect(throws: AppError.packNotFound) { try await mock.pack(coachID: aylin, id: pendingID) }
        await #expect(throws: AppError.packNotFound) { try await mock.cancel(coachID: aylin, id: pendingID) }

        _ = try await mock.close(coachID: marta, id: activeID)
        world.clock.now += AppConfig.Coaches.bookingsLookback - 1
        #expect(try await mock.packs(as: .booker).map(\.id) == [activeID], "a closed pack is kept as long as the bookings")
        world.clock.now += 1
        #expect(try await mock.packs(as: .booker).isEmpty)
        await #expect(throws: AppError.packNotFound) { try await mock.close(coachID: marta, id: activeID) }
    }

    /// What the conversation of two people tells of: every pack between them, oldest first, as the caller reads it.
    @Test func theConversationOfTwoReadsTheirPacks() async throws {
        let again = try await mock.request(world.packRequest(of: marta, offerID: lesson, sessions: 10))

        #expect(mock.packs(with: marta).map(\.id) == [activeID, again.id] && mock.packs(with: aylin).map(\.id) == [pendingID])
        #expect(mock.packs(with: marta).first?.used == 3 && mock.packs(with: marta).first?.bookerId == caller)
        #expect(mock.packs(with: MockCoachFixtures.jonasID).isEmpty)

        let coaching = MockCoachWorld(callerIsCoach: true).mock
        let piotr = coaching.packs(with: MockCoachFixtures.personID("Piotr"))
        #expect(piotr.map(\.id) == [MockCoachFixtures.piotrPackRequestID] && piotr.first?.coachId == caller)
        #expect(coaching.packs(with: MockCoachFixtures.personID("Mia")).first?.status == .active)
    }
}
