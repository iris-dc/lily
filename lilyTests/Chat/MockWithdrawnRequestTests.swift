import Foundation
import Testing
@testable import lily

/// A request taken back while it waited, in the mock world as the backend tells it: the conversation of the two
/// carries a `withdrawn` row in the name of the person who asked, and the coach is owed a `booking_withdrawn`
/// notice; neither says that a session was cancelled. The coach's own cancel of a waiting request and a
/// confirmed session called off by either side stay cancellations. A row that settles a session names a place
/// only where the booking has a venue.
@MainActor
struct MockWithdrawnRequestTests {
    private static let caller = TestFixtures.user.id
    private typealias Fixtures = MockCoachFixtures

    /// Every notice the world has earned by its clock, whoever it is for.
    private func notices(of world: MockCoachWorld) -> [MockCoachingNotice] {
        MockCoachingNotices(bookings: Array(world.mock.storedBookings.values),
                            packs: Array(world.mock.storedPacks.values),
                            endedProposals: world.mock.endedProposals,
                            withdrawnAt: world.mock.withdrawnAt)
            .earned(at: world.clock.now)
    }

    /// What the rows of one booking are, in a word each: `request`, or the event of an update.
    private func names(of bookingID: String, in rows: [ChatMessage]) -> [String] {
        rows.filter { $0.booking?.bookingId == bookingID }
            .map { $0.kind == .bookingRequested ? "request" : $0.booking?.event?.wireName ?? "?" }
    }

    /// The caller takes back the request that waits for Marta: the conversation gains one row, theirs, that
    /// says `withdrawn` and names no side, once however often it is read; Marta is owed the notice.
    @Test func theBookersWithdrawalPostsTheWithdrawnRowAndTellsTheCoach() async throws {
        let talk = MockConversations()
        let mock = talk.world.mock
        let request = try #require(mock.storedBookings[Fixtures.callerPendingBookingID])
        let before = try await talk.rows(with: Fixtures.martaID)
        #expect(names(of: request.id, in: before) == ["request"], "the premise: it waits")

        talk.world.clock.advance(by: .hour)
        let answer = try await mock.cancel(id: request.id)
        #expect(answer.status == .cancelled && answer.cancelledBy == .booker && answer.answeredAt == nil)
        #expect(mock.storedBookings[request.id]?.isWithdrawnRequest == true)

        let after = try await talk.rows(with: Fixtures.martaID)
        #expect(after.count == before.count + 1 && Array(after.dropLast()) == before)
        #expect(names(of: request.id, in: after) == ["request", "withdrawn"], "no session was cancelled")
        let row = try #require(after.last)
        #expect(row.kind == .bookingUpdate && row.isSystem && row.text == nil && !row.isUnprompted)
        #expect(row.senderUserId == Self.caller && row.sentAt == talk.world.clock.now, "theirs, stamped as it is added")
        let card = try #require(row.booking)
        #expect(card.event == .withdrawn && card.bookingId == request.id && card.offerName == request.offer.name)
        #expect(card.startsAt == request.startsAt && card.minutes == request.offer.minutes)
        #expect(card.cancelledBy == nil && card.place == nil && card.meetingPoint == nil && card.proposedStartsAt == nil)
        #expect(row.bookingSide(of: Self.caller) == .booker && card.updateTitle?.contains("withdrawn") == true)
        #expect(talk.world.logger.count(in: .chat, at: .debug, mentioning: "Mock withdrawn row added", request.id) == 1)

        let told = notices(of: talk.world)
        #expect(told.map { $0.kind } == [.bookingWithdrawn] && told.map { $0.recipientID } == [Fixtures.martaID])
        #expect(told.first?.booking?.recipientRole == .coach && told.first?.booking?.cancelledBy == .booker)
        #expect(told.first?.key == "\(request.id)#withdrawn" && told.first?.at == talk.world.clock.now)

        talk.world.clock.advance(by: .day)
        let later = try await talk.rows(with: Fixtures.martaID)
        #expect(later == after, "once, however often the conversation is read")
    }

    /// A client's request taken back, as their own device would have left it in the world: the conversation
    /// carries the row in the client's name, the caller reads it as the coach, and the notice is the caller's.
    @Test func aClientsWithdrawalStandsInTheClientsNameAndIsToldToTheCoach() async throws {
        let talk = MockConversations(callerIsCoach: true)
        let mock = talk.world.mock
        let request = try #require(mock.storedBookings[Fixtures.piotrRequestID])
        mock.storedBookings[request.id] = request.cancelling(by: .booker)
        mock.withdrawnAt[request.id] = talk.world.clock.now

        let rows = try await talk.rows(with: request.bookerId)
        #expect(names(of: request.id, in: rows) == ["request", "withdrawn"])
        let row = try #require(rows.last)
        #expect(row.senderUserId == request.bookerId && row.senderName == request.bookerName)
        #expect(row.bookingSide(of: Self.caller) == .coach, "the caller reads it as the coach")
        let line = try #require(row.booking?.updateSentence(isOwn: false, sender: row.senderName))
        #expect(line.contains(request.bookerName) && line.contains("withdraws") && !line.contains("cancel"), "\(line)")

        let told = notices(of: talk.world)
        #expect(told.map { $0.kind } == [.bookingWithdrawn] && told.map { $0.recipientID } == [Fixtures.callerMarker])
        #expect(told.first?.booking?.bookingId == request.id && told.first?.booking?.recipientRole == .coach)
    }

    /// Only the booker's taking back of a request that still waited is a withdrawal: the coach's cancel of a
    /// waiting request, and a confirmed session called off by the person who booked it, are cancellations that
    /// name their side.
    @Test func theCoachsCancelAndAConfirmedSessionsCancelStayCancellations() async throws {
        let coaching = MockConversations(callerIsCoach: true)
        let request = try #require(coaching.world.mock.storedBookings[Fixtures.piotrRequestID])
        let byCoach = try await coaching.world.mock.cancel(id: request.id)
        #expect(byCoach.cancelledBy == .coach && coaching.world.mock.storedBookings[request.id]?.isWithdrawnRequest == false)
        let withPiotr = try await coaching.rows(with: request.bookerId)
        #expect(names(of: request.id, in: withPiotr) == ["request", "cancelled"])
        #expect(withPiotr.last?.booking?.cancelledBy == .coach && withPiotr.last?.senderUserId == Self.caller)
        #expect(!notices(of: coaching.world).contains { $0.kind == .bookingWithdrawn })

        let talk = MockConversations()
        let session = Fixtures.callerUpcomingBookingID
        _ = try await talk.world.mock.cancel(id: session)
        #expect(talk.world.mock.storedBookings[session]?.isWithdrawnRequest == false, "it had been approved")
        let withAylin = try await talk.rows(with: Fixtures.aylinID)
        #expect(names(of: session, in: withAylin) == ["request", "approved", "cancelled"])
        #expect(withAylin.last?.booking?.cancelledBy == .booker)
        #expect(notices(of: talk.world).isEmpty, "a confirmed session called off is not read off the world")
    }

    /// The posting itself: keyed once per booking under its event, the booker's, at the moment it is added.
    @Test func theWithdrawalIsPostedOnceUnderItsOwnKey() throws {
        let world = MockCoachWorld()
        let request = try #require(world.mock.storedBookings[Fixtures.callerPendingBookingID])
        let taken = request.cancelling(by: .booker)
        let late = request.startsAt + .day

        let postings = MockBookingRows(booking: taken, invitation: nil, ended: []).postings(at: late)
        #expect(postings.map { $0.row.name } == ["request", "withdrawn"], "taken back, it neither lapsed nor was cancelled")
        let posting = try #require(postings.last)
        #expect(posting.key == "\(request.id)#withdrawn" && posting.at == late)
        #expect(posting.row.actor(of: taken) == .booker && posting.row.kind == .bookingUpdate && !posting.row.isAnswer)
        #expect(posting.payload?.event == .withdrawn && posting.payload?.startsAt == request.startsAt)
        #expect(posting.payload?.cancelledBy == nil)

        let moved = request.proposing(.fixture(startsAt: request.startsAt - .hour, for: request, by: .coach))
        let names = MockBookingRows(booking: moved.cancelling(by: .booker), invitation: nil, ended: [])
            .postings(at: late)
            .map { $0.row.name }
        #expect(names == ["request", "withdrawn"], "the proposed time that waited with the request goes with it")
    }

    /// A row that settles a session says where the two meet only when the booking has a venue: the spot of a
    /// coach without one is the centre of an area, and the backend sends no position without a venue's name.
    @Test func aSettlingRowNamesAPlaceOnlyWithAVenue() throws {
        let now = MockCoachWorld.start
        func approval(of booking: Booking) throws -> BookingRef {
            let approved = booking.approving(at: now)
            let postings = MockBookingRows(booking: approved, invitation: nil, ended: []).postings(at: now)
            return try #require(postings.first { $0.row.isAnswer }?.payload)
        }

        let atAClub = try approval(of: .fixture())
        #expect(atAClub.event == .approved && atAClub.locationName == "Tennis Club Tiergarten")
        #expect(atAClub.place?.coordinate == AppConfig.Location.mockCenter && atAClub.placeLine != nil)

        let nowhere = try approval(of: .fixture(coach: .fixture(venueName: nil)))
        #expect(nowhere.event == .approved && nowhere.locationName == nil && nowhere.meetingPoint == nil)
        #expect(nowhere.latitude == nil && nowhere.longitude == nil, "no position without a venue")
        #expect(nowhere.place == nil && nowhere.placeLine == nil && nowhere.wayThere(at: now) == nil)

        let blank = try approval(of: .fixture(coach: .fixture(venueName: "  ")))
        #expect(blank.locationName == nil && blank.latitude == nil, "a blank name is no venue")
    }
}
