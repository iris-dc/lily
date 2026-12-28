import Foundation
@testable import lily

/// One write about a new time or the notes, as the scriptable bookings fake was asked it. Which proposal an
/// accept or a decline named is in the fake's `namedProposalIDs`.
enum SessionChange: Equatable {
    case proposed(id: String, startsAt: Date)
    case accepted(id: String)
    case declined(id: String)
    case withdrew(id: String)
    case noted(id: String, SessionNotesDraft)
    case removedNotes(id: String)
}

/// One read of the starts a booking could move to, as the scriptable bookings fake was asked it.
struct MoveSlotRequest: Equatable {
    let bookingID: String
    let from: CalendarDay
    let days: Int
}

/// A new time and the notes on the scriptable bookings fake: recorded, then stored the way the backend would,
/// through the fake's scripted failures and its lost answer. The proposer is `cancellingSide`, the side the caller
/// is on. An answer that names another proposal than the one the stored booking carries is refused as the
/// backend refuses it, before anything scripted: a stale screen's answer moves nothing.
extension FakeBookingRepository {
    func propose(id: String, startsAt: Date) async throws -> Booking {
        sessionChanges.append(.proposed(id: id, startsAt: startsAt))
        return try await change(id) { [cancellingSide] booking in
            booking.proposing(.fixture(startsAt: startsAt, for: booking, by: cancellingSide))
        }
    }

    func acceptProposal(id: String, proposalID: String?) async throws -> Booking {
        sessionChanges.append(.accepted(id: id))
        namedProposalIDs.append(proposalID)
        try requireStanding(proposalID, on: id)
        return try await change(id) { $0.acceptingProposal(at: .now) }
    }

    func declineProposal(id: String, proposalID: String?) async throws -> Booking {
        sessionChanges.append(.declined(id: id))
        namedProposalIDs.append(proposalID)
        try requireStanding(proposalID, on: id)
        return try await change(id) { $0.droppingProposal() }
    }

    func withdrawProposal(id: String) async throws -> Booking {
        sessionChanges.append(.withdrew(id: id))
        return try await change(id) { $0.droppingProposal() }
    }

    func saveNotes(id: String, _ draft: SessionNotesDraft) async throws -> Booking {
        sessionChanges.append(.noted(id: id, draft))
        return try await change(id) { $0.writingNotes(draft, at: .now) }
    }

    func removeNotes(id: String) async throws -> Booking {
        sessionChanges.append(.removedNotes(id: id))
        return try await change(id) { $0.removingNotes() }
    }

    func moveSlots(bookingID: String, from day: CalendarDay, days: Int) async throws -> CoachSlots {
        moveSlotRequests.append(MoveSlotRequest(bookingID: bookingID, from: day, days: days))
        await moveSlotsHold.wait()
        if let moveSlotsError { throw moveSlotsError }
        return movableSlots
    }

    /// `PROPOSAL_NOT_FOUND` for an answer that names a proposal while the stored booking carries another.
    private func requireStanding(_ proposalID: String?, on id: String) throws {
        guard let proposalID, let standing = stored[id]?.proposal, standing.id != proposalID else { return }
        throw AppError.proposalNotFound
    }
}

/// An answer that names no proposal, for the suites that are not about which one is answered.
extension BookingRepository {
    func acceptProposal(id: String) async throws -> Booking {
        try await acceptProposal(id: id, proposalID: nil)
    }

    func declineProposal(id: String) async throws -> Booking {
        try await declineProposal(id: id, proposalID: nil)
    }
}

/// The parked writer answers nothing for a new time or the notes, as for its other writes it does not park.
extension ParkedBookingWriter {
    func propose(_ booking: Booking, startsAt: Date) async -> Booking? { nil }

    func acceptProposal(_ booking: Booking) async -> Booking? { nil }

    func declineProposal(_ booking: Booking) async -> Booking? { nil }

    func withdrawProposal(_ booking: Booking) async -> Booking? { nil }

    func saveNotes(_ booking: Booking, _ draft: SessionNotesDraft) async -> Booking? { nil }

    func removeNotes(_ booking: Booking) async -> Booking? { nil }
}

extension BookingProposal {
    /// A proposal for `booking` to start at `startsAt` and keep its length, made an hour before the booking's
    /// own start unless a test says when.
    static func fixture(id: String = "9e771e00-0000-4000-8000-000000000001",
                        startsAt: Date,
                        for booking: Booking,
                        by side: BookingRole = .coach,
                        createdAt: Date? = nil) -> BookingProposal {
        BookingProposal(id: id,
                        startsAt: startsAt,
                        endsAt: startsAt.addingTimeInterval(booking.endsAt.timeIntervalSince(booking.startsAt)),
                        by: side,
                        createdAt: createdAt ?? booking.startsAt - .hour)
    }
}

extension Booking {
    /// The booking with a proposal by `side` to start `offset` after its own start.
    func proposed(by side: BookingRole = .coach, movingBy offset: TimeInterval = .day) -> Booking {
        proposing(.fixture(startsAt: startsAt + offset, for: self, by: side))
    }

    /// The booking as the backend sends it once the account of the person who booked was deleted. It goes
    /// through the wire's own shape, since nothing on a device deletes another person's account and the app has
    /// no copy that says so.
    func withBookerGone() throws -> Booking {
        try flagged("bookerDeleted")
    }

    /// The same once the coach's account was deleted: a coach as the app holds one carries no such flag, so
    /// a booking comes by it through the wire alone. A booking that cannot make the trip is answered as it
    /// was, and the test that asked fails on what it expects of a coach who is gone.
    func withCoachGone() -> Booking {
        (try? flagged("coachDeleted")) ?? self
    }

    private func flagged(_ key: String) throws -> Booking {
        let encoded = try APIJSONCoding.makeEncoder().encode(self)
        guard var object = try JSONSerialization.jsonObject(with: encoded) as? [String: Any] else {
            throw APIError.decodingFailed
        }
        object[key] = true
        return try APIJSONCoding.makeDecoder().decode(Booking.self, from: JSONSerialization.data(withJSONObject: object))
    }
}

/// Bookings as the contract of a new time and of the notes shapes them (the contact plan's 3.1 and 3.2), written
/// from the contract, not copied from Laurel's suites: a confirmed session with a proposal standing, and a
/// finished one with notes that were edited once.
extension ContractSamples {
    /// A confirmed session whose coach proposed a start an hour later, as its booker reads it.
    static let bookingWithProposal = #"""
    {"id":"b00c1e00-0000-4000-8000-000000000004","coachId":"sub-9","coachName":"Marta Kowalska","bookerId":"sub-1",\#
    "bookerName":"Piotr","offer":{"id":"0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d","name":"Private lesson","minutes":60,\#
    "price":{"amount":45,"currencyCode":"EUR"}},"startsAt":"2026-12-12T11:00:00Z","endsAt":"2026-12-12T12:00:00Z",\#
    "status":"approved","types":["tennis"],"locationName":"Tennis Club Tiergarten","latitude":52.5127,\#
    "longitude":13.337,"timeZone":"Europe/Berlin","createdAt":"2026-12-06T12:00:00Z",\#
    "answeredAt":"2026-12-07T09:00:00Z","reviewed":false,"canReview":false,\#
    "proposal":{"id":"9e771e00-0000-4000-8000-000000000001","startsAt":"2026-12-12T12:00:00Z",\#
    "endsAt":"2026-12-12T13:00:00Z","by":"coach","createdAt":"2026-12-10T08:30:00Z"}}
    """#
    /// A finished session with its coach's notes, edited once; `homework` and `updatedAt` are the optional parts.
    static let bookingWithNotes = #"""
    {"id":"b00c1e00-0000-4000-8000-000000000005","coachId":"sub-9","coachName":"Marta Kowalska","bookerId":"sub-1",\#
    "bookerName":"Piotr","offer":{"id":"0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d","name":"Private lesson","minutes":60,\#
    "price":{"amount":45,"currencyCode":"EUR"}},"startsAt":"2026-12-01T17:00:00Z","endsAt":"2026-12-01T18:00:00Z",\#
    "status":"approved","types":["tennis"],"locationName":"Tennis Club Tiergarten","latitude":52.5127,\#
    "longitude":13.337,"timeZone":"Europe/Berlin","createdAt":"2026-11-27T12:00:00Z",\#
    "answeredAt":"2026-11-28T09:00:00Z","reviewed":true,"canReview":false,\#
    "notes":{"summary":"We worked on your backhand.","homework":"Ten minutes of shadow swings a day.",\#
    "writtenAt":"2026-12-01T20:00:00Z","updatedAt":"2026-12-02T08:00:00Z"}}
    """#
    /// The same notes as the first save leaves them, with nothing to do at home: `summary` and `writtenAt` alone.
    static let bareNotes = #"{"summary":"We worked on your backhand.","writtenAt":"2026-12-01T20:00:00Z"}"#
}
