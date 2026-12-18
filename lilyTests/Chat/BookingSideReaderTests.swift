import Foundation
import SwiftUI
import Testing
@testable import lily

/// Which side a booking's row of a conversation opens for its reader: the room's rows first, then what the app
/// holds of the caller's own bookings and coach, and the booker's side for whoever is no coach.
@MainActor
struct BookingSideReaderTests {
    private typealias Samples = ContractSamples

    private static let coach = "sub-7"
    private static let booker = "sub-2"
    private static let bookingID = "b00c1e00-0000-4000-8000-000000000001"
    /// The rows that name no side: the four about a new time, and a cancellation that does not say whose it was.
    private static let untold = [Samples.bookingTimeProposedRow, Samples.bookingTimeProposedByCoachRow,
                                 Samples.bookingTimeAcceptedRow, Samples.bookingTimeDeclinedRow,
                                 Samples.bookingTimeWithdrawnRow, Samples.bookingCancelledBySomeoneRow]

    private let identity = FakeIdentityProvider(currentUserID: Self.coach)
    private let myBookings = SpyBookingsStore()
    private let myCoach = SpyCoachProfileStore()
    private let logger = SpyLogger()

    private var reader: BookingSideReader {
        BookingSideReader(identity: identity, bookings: myBookings, coach: myCoach, logger: logger)
    }

    private func row(_ json: String) throws -> ChatMessage {
        try Samples.decode(ChatMessage.self, from: json)
    }

    /// The lines that say a side was settled without the room's word.
    private var settledLines: Int {
        logger.count(in: .coaches, at: .debug, mentioning: Self.bookingID, "names no side")
    }

    /// A row of the booking that names its side places the reader, whatever the stores hold: the coach of the
    /// conversation with the booking among "their own", the booker while a coach themselves.
    @Test func theRoomsWordStandsWhateverTheStoresHold() throws {
        let request = try row(Samples.bookingRequestedRow)
        myBookings.bookings = [.fixture(id: Self.bookingID)]
        for time in try Self.untold.map(row) {
            #expect(reader.side(reading: time, among: [request, time]) == .coach, "\(time.id)")
        }
        #expect(reader.side(reading: request, among: []) == .coach, "a row that says so itself")

        identity.currentUserID = Self.booker
        myBookings.bookings = []
        myCoach.coach = Coach.fixture(id: Self.booker)
        for time in try Self.untold.map(row) {
            #expect(reader.side(reading: time, among: [time, request]) == .booker, "\(time.id)")
        }
        #expect(settledLines == 0, "nothing was settled past the room")
    }

    /// The room holds no other row of the booking (a cleared chat, an earlier page, a request never posted)
    /// and the caller is a coach who did not book it: the session is a client's.
    @Test func aRowAloneInTheRoomIsAClientsToACoachWhoDidNotBookIt() throws {
        myCoach.coach = Coach.fixture(id: Self.coach)
        myBookings.bookings = [.fixture(id: "b00c1e00-0000-4000-8000-000000000009")]
        let ofAnother = try row(Samples.bookingRequestedRow.replacingOccurrences(of: "000000000001", with: "000000000002"))
        let rows = try Self.untold.map(row)
        for time in rows {
            #expect(reader.side(reading: time, among: [time]) == .coach, "\(time.id)")
            #expect(reader.side(reading: time, among: [ofAnother, time]) == .coach, "another booking's row says nothing")
        }
        #expect(settledLines == 2 * rows.count, "each settling is logged, by the booking's id")
    }

    /// A coach books with other coaches too: a booking among the caller's own is read as the person who booked.
    @Test func aBookingAmongTheCallersOwnIsReadAsItsBookerByACoachToo() throws {
        myCoach.coach = Coach.fixture(id: Self.coach)
        myBookings.bookings = [.fixture(id: "b00c1e00-0000-4000-8000-000000000009"), .fixture(id: Self.bookingID)]
        for time in try Self.untold.map(row) {
            #expect(reader.side(reading: time, among: [time]) == .booker, "\(time.id)")
        }
    }

    /// Whoever is no coach has one pane, and a row that is no booking's opens nothing to settle.
    @Test func whoeverIsNoCoachReadsAsTheBooker() throws {
        for time in try Self.untold.map(row) {
            #expect(reader.side(reading: time, among: [time]) == .booker, "\(time.id)")
        }
        identity.currentUserID = nil
        let proposed = try row(Samples.bookingTimeProposedRow)
        #expect(reader.side(reading: proposed, among: [proposed]) == .booker, "a guest")
        let settled = settledLines
        myCoach.coach = Coach.fixture(id: Self.coach)
        #expect(reader.side(reading: .fixture(id: "m1"), among: []) == .booker && settledLines == settled)
    }

    /// The tap, end to end: a coach's new-time card that stands alone lands over Coaching, not My sessions.
    @Test func aCoachWhoTapsANewTimeThatStandsAloneLandsOverCoaching() async throws {
        myCoach.coach = Coach.fixture(id: Self.coach)
        let navigation = AppNavigation()
        let opener = BookingNoticeOpener(coach: myCoach,
                                         changes: ChangeTracker(),
                                         places: ShellPlaceKeeper(over: navigation, logger: logger),
                                         navigation: navigation,
                                         logger: logger)
        let proposed = try row(Samples.bookingTimeProposedRow)

        let role = reader.side(reading: proposed, among: [proposed])
        await opener.open(for: role, bookingID: Self.bookingID, from: "a conversation", tellingTheLists: false)

        #expect(navigation.selectedTab == .coaches && navigation.coachesSegment == .coaching)
        #expect(navigation.coachesPath == NavigationPath([SessionDestination(bookingID: Self.bookingID, role: .coach)]))
    }
}
