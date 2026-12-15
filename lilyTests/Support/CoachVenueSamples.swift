import Foundation
@testable import lily

/// The coaches wire shapes of a coach without a venue, as the contract words them: the venue's name is left out,
/// never `null` and never empty, and the spot is there as ever, except on a conversation's row, which names no
/// place without a venue. Made from the samples of a coach with a venue by taking the name out, until Laurel's
/// strict-JSON suites have samples of their own to copy.
extension ContractSamples {
    private static let venue = #""locationName":"Tennis Club Tiergarten","#

    /// A listed coach who agrees a place with each client.
    static let coachWithoutVenue = coach.replacingOccurrences(of: venue, with: "")
    /// The same as its owner reads it.
    static let ownCoachWithoutVenue = ownCoach.replacingOccurrences(of: venue, with: "")
    /// `GET /api/coaches`: a coach with a venue and one without in one page.
    static let coachListWithoutVenue = #"{"items":[\#(coach),\#(coachWithoutVenue)]}"#
    /// A request waiting with such a coach: the snapshot of the place is the spot alone.
    static let bookingWithoutVenue = booking.replacingOccurrences(of: venue, with: "")
    /// `booking_approved` in the inbox for such a session.
    static let inboxBookingApprovedWithoutVenue = inboxBookingApproved.replacingOccurrences(of: venue, with: "")
    /// The approval's row in the conversation of the two: no place at all. The backend sends a row's position
    /// only with a venue's name, and a meeting point only at a venue.
    static let bookingApprovedRowWithoutVenue = bookingApprovedRow
        .replacingOccurrences(of: venue, with: "")
        .replacingOccurrences(of: #""latitude":52.5183,"longitude":13.3398,"#, with: "")
        .replacingOccurrences(of: #","meetingPoint":"clubhouse door, court 3""#, with: "")
}
