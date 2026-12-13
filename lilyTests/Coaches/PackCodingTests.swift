import Foundation
import Testing
@testable import lily

/// The session packs' wire shapes, decoded and encoded with the app's conventions: everything a pack adds to an
/// offer, a booking and a booking request is optional, omitted when there is none and never `null`.
struct PackCodingTests {
    @Test func anOfferDecodesThePacksItLists() throws {
        let offer = try ContractSamples.decode(CoachOffer.self, from: ContractSamples.offerWithPacks)

        #expect(offer.packs == [.fixture(sessions: 5, euros: 210), .fixture(sessions: 10, euros: 400)])
        #expect(offer.listedPacks.map(\.sessions) == [5, 10] && offer.hasValidPacks)
        #expect(offer.name == "Private lesson" && offer.minutes == 60 && offer.price == Price(amount: 45, currencyCode: "EUR"))
    }

    /// An older backend sends no key, and one that sends an empty list means the same: no packs.
    @Test func anOfferWithoutPacksOrWithAnEmptyListHasNone() throws {
        let coach = try ContractSamples.decode(Coach.self, from: ContractSamples.coach)
        #expect(coach.offers.allSatisfy { $0.packs == nil && $0.listedPacks.isEmpty && $0.hasValidPacks })

        let empty = #"{"id":"o1","name":"Private lesson","minutes":60,"price":{"amount":45,"currencyCode":"EUR"},"packs":[]}"#
        let offer = try ContractSamples.decode(CoachOffer.self, from: empty)
        #expect(offer.packs == nil && offer == CoachOffer.fixture(id: "o1"), "it equals the offer as it is sent")
    }

    /// The packs travel inside the offer, so the coach's save carries them; an offer without any has no key.
    @Test func anOfferIsSentWithItsPacksAndWithoutAKeyWhenItHasNone() throws {
        let sent = try ContractSamples.jsonObject(of: CoachOffer.fixture(packs: [.fixture()]))
        let packs = try #require(sent["packs"] as? [[String: Any]])
        let price = try #require(packs.first?["price"] as? [String: Any])
        let sessions = packs.first?["sessions"] as? Int
        let amount = price["amount"] as? Double
        let currency = price["currencyCode"] as? String
        #expect(packs.count == 1 && sessions == 5 && amount == 210 && currency == "EUR")

        let bare = try ContractSamples.jsonObject(of: CoachOffer.fixture())
        #expect(Set(bare.keys) == ["id", "name", "minutes", "price"], "no key for packs, never null")
        #expect(CoachOffer.fixture(packs: []).packs == nil, "an empty list is none")
    }

    @Test func thePayloadOfTheCoachsSaveCarriesEachOffersPacks() throws {
        var draft = CoachDraft.fixture()
        draft.offers = [.fixture(name: " Lesson ", packs: [.fixture(sessions: 5, euros: 200)]), .fixture(id: "trial", euros: nil)]

        let payload = try #require(SaveCoachPayload(draft: draft))
        #expect(payload.offers.map(\.name) == ["Lesson", "Private lesson"], "names trimmed as before")
        #expect(payload.offers[0].packs == [.fixture(sessions: 5, euros: 200)] && payload.offers[1].packs == nil)
        let sent = try ContractSamples.jsonObject(of: payload)
        let offers = try #require(sent["offers"] as? [[String: Any]])
        let keys = offers.map { Set($0.keys) }
        #expect(keys == [["id", "name", "minutes", "price", "packs"], ["id", "name", "minutes"]])
    }

    @Test func aPendingPackDecodesWithoutItsOptionals() throws {
        let pack = try ContractSamples.decode(SessionPack.self, from: ContractSamples.pendingPack)

        #expect(pack.id == "9ac4e700-0000-4000-8000-000000000002" && pack.coachId == "sub-9" && pack.bookerId == "sub-1")
        #expect(pack.coachName == "Aylin Demir" && pack.bookerName == "Piotr" && !pack.isCoachDeleted && !pack.isBookerDeleted)
        #expect(pack.offer == PackOffer(id: "1b2c3d4e-5f6a-4b7c-9d8e-0f1a2b3c4d5e", name: "Running form check", minutes: 60))
        #expect(pack.sessions == 5 && pack.price == Price(amount: 135, currencyCode: "EUR"))
        #expect(pack.terms == OfferPack.fixture(sessions: 5, euros: 135))
        #expect(pack.status == .pending && pack.used == 0 && pack.remaining == 5)
        #expect(pack.closedBy == nil && pack.answeredAt == nil && pack.closedAt == nil && pack.endedAt == nil)
        #expect(pack.createdAt == APIJSONCoding.parseInstant("2026-12-06T07:00:00Z"))
    }

    @Test func anActiveAndAClosedPackDecodeEveryContractField() throws {
        let active = try ContractSamples.decode(SessionPack.self, from: ContractSamples.activePack)
        #expect(active.status == .active && active.used == 3 && active.remaining == 2 && active.canBook)
        #expect(active.answeredAt == APIJSONCoding.parseInstant("2026-11-25T09:00:00Z") && active.endedAt == nil)

        let closed = try ContractSamples.decode(SessionPack.self, from: ContractSamples.closedPack)
        #expect(closed.status == .closed && closed.closedBy == .coach && closed.remaining == 0 && !closed.canBook)
        #expect(closed.isCoachDeleted && closed.isBookerDeleted)
        #expect(closed.closedAt == APIJSONCoding.parseInstant("2026-11-30T18:00:00Z") && closed.endedAt == closed.closedAt)
    }

    /// A pack whose every session took place is closed by the backend, by nobody: it decodes without the side,
    /// offers nothing, and is told from a pack one side closed.
    @Test func aPackThatEndedByItselfDecodesWithoutAClosingSide() throws {
        let finished = try ContractSamples.decode(SessionPack.self, from: ContractSamples.finishedPack)

        #expect(finished.status == .closed && finished.closedBy == nil && finished.used == 5 && finished.remaining == 0)
        #expect(finished.closedAt == APIJSONCoding.parseInstant("2026-12-01T10:00:00Z") && finished.endedAt == finished.closedAt)
        #expect(!finished.canBook && !finished.canClose(as: .booker) && !finished.canClose(as: .coach))
        let keys = try Set(ContractSamples.jsonObject(of: finished).keys)
        #expect(!keys.contains("closedBy"), "omitted, never null")
        let active = try ContractSamples.decode(SessionPack.self, from: ContractSamples.activePack)
        #expect(active.counting(used: 5).finishing(at: .now).closedBy == nil, "as the mock closes one")
    }

    /// A status or a closing side a newer backend names never fails the list: the pack keeps the name and
    /// offers nothing.
    @Test func aPackOfAnUnseenStatusOrSideStillDecodes() throws {
        let json = ContractSamples.closedPack
            .replacingOccurrences(of: #""status":"closed""#, with: #""status":"frozen","frozenBy":"operator""#)
            .replacingOccurrences(of: #""closedBy":"coach""#, with: #""closedBy":"operator""#)
        let pack = try ContractSamples.decode(SessionPack.self, from: json)

        #expect(pack.status == .unknown("frozen") && pack.status.isUnknown && pack.closedBy == .unknown("operator"))
        #expect(!pack.canBook && pack.endedAt == nil)
        #expect(!pack.canAnswer(as: .coach) && !pack.canWithdraw(as: .booker) && !pack.canClose(as: .coach))
        #expect(PackStatus.known.map(\.wireName) == ["pending", "active", "declined", "cancelled", "closed"])
    }

    @Test func theListIsReadFromUnderItsOwnKey() throws {
        let answer = try ContractSamples.decode(PacksResponse.self, from: ContractSamples.packList)
        #expect(answer.packs.map(\.status) == [.pending, .active])
        let none = try ContractSamples.decode(PacksResponse.self, from: #"{"packs":[]}"#)
        #expect(none.packs.isEmpty)
    }

    /// A pack round-trips through the app's coding, so a mock answers what the backend would.
    @Test func aPackSurvivesARoundTrip() throws {
        let samples = [ContractSamples.pendingPack, ContractSamples.activePack, ContractSamples.closedPack,
                       ContractSamples.finishedPack]
        for sample in samples {
            let pack = try ContractSamples.decode(SessionPack.self, from: sample)
            let data = try APIJSONCoding.makeEncoder().encode(pack)
            let again = try APIJSONCoding.makeDecoder().decode(SessionPack.self, from: data)
            #expect(again == pack)
        }
    }

    @Test func aBookingSaysWhichPackItWasTakenFrom() throws {
        let taken = try ContractSamples.decode(Booking.self, from: ContractSamples.bookingFromPack)
        #expect(taken.packId == "9ac4e700-0000-4000-8000-000000000001" && taken.packSessions == 5)

        let alone = try ContractSamples.decode(Booking.self, from: ContractSamples.booking)
        #expect(alone.packId == nil && alone.packSessions == nil)
        let keys = try Set(ContractSamples.jsonObject(of: alone).keys)
        #expect(!keys.contains("packId") && !keys.contains("packSessions"), "omitted, never null")
        let moved = alone.takenFromPack(id: "p1", sessions: 10)
        #expect(moved.packId == "p1" && moved.packSessions == 10)
    }

    @Test func aBookingRequestNamesItsPackOnlyWhenItHasOne() throws {
        let alone = try ContractSamples.jsonObject(of: BookingRequestPayload(request: .fixture()))
        #expect(Set(alone.keys) == ["clientBookingId", "offerId", "startsAt", "minutes", "price"])

        var request = BookingRequest.fixture()
        request.packID = "p1"
        let fromPack = try ContractSamples.jsonObject(of: BookingRequestPayload(request: request))
        let named = fromPack["packId"] as? String
        #expect(named == "p1" && Set(fromPack.keys) == Set(alone.keys).union(["packId"]))
        #expect(BookingRequest(coachID: "c", offer: .fixture(), startsAt: .now, packID: "p2").packID == "p2")
    }

    /// The length of a session travels with the pack, as the person saw it on the offer: the backend refuses a
    /// pack of sessions that were given another length since.
    @Test func aPackRequestSendsItsIdTheOfferAndThePackAsSeen() throws {
        let offer = CoachOffer.fixture(minutes: 90, packs: [.fixture(sessions: 10, euros: 400)])
        let request = PackRequest(coachID: "coach-1", offer: offer, pack: .fixture(sessions: 10, euros: 400))
        let sent = try ContractSamples.jsonObject(of: PackRequestPayload(request: request))
        let price = try #require(sent["price"] as? [String: Any])
        let (id, offerID, sessions) = (sent["clientPackId"] as? String, sent["offerId"] as? String, sent["sessions"] as? Int)
        let (amount, currency, minutes) = (price["amount"] as? Double, price["currencyCode"] as? String, sent["minutes"] as? Int)

        #expect(Set(sent.keys) == ["clientPackId", "offerId", "sessions", "price", "minutes"])
        #expect(id == request.clientPackId && offerID == request.offer.id && sessions == 10)
        #expect(amount == 400 && currency == "EUR" && minutes == 90)
    }
}
