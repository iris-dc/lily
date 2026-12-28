import Foundation
@testable import lily

/// The session packs' wire shapes as the contact plan's phase 4 contract states them (4.1 and 4.2): an offer
/// with packs, a pack as each side reads it at each end of its life, the list, and a booking taken from a pack.
extension ContractSamples {
    /// An offer that lists two packs, each priced whole in the offer's currency.
    static let offerWithPacks = #"""
    {"id":"0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d","name":"Private lesson","minutes":60,\#
    "price":{"amount":45,"currencyCode":"EUR"},\#
    "packs":[{"sessions":5,"price":{"amount":210,"currencyCode":"EUR"}},\#
    {"sessions":10,"price":{"amount":400,"currencyCode":"EUR"}}]}
    """#
    /// A request that waits for the coach: nothing used, no `closedBy`, `answeredAt` or `closedAt`.
    static let pendingPack = #"""
    {"id":"9ac4e700-0000-4000-8000-000000000002","coachId":"sub-9","coachName":"Aylin Demir","bookerId":"sub-1",\#
    "bookerName":"Piotr","offer":{"id":"1b2c3d4e-5f6a-4b7c-9d8e-0f1a2b3c4d5e","name":"Running form check","minutes":60},\#
    "sessions":5,"price":{"amount":135,"currencyCode":"EUR"},"status":"pending","used":0,"remaining":5,\#
    "createdAt":"2026-12-06T07:00:00Z"}
    """#
    /// An approved pack with three of its five sessions taken.
    static let activePack = #"""
    {"id":"9ac4e700-0000-4000-8000-000000000001","coachId":"sub-9","coachName":"Marta Kowalska","bookerId":"sub-1",\#
    "bookerName":"Piotr","offer":{"id":"0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d","name":"Private lesson","minutes":60},\#
    "sessions":5,"price":{"amount":210,"currencyCode":"EUR"},"status":"active","used":3,"remaining":2,\#
    "createdAt":"2026-11-24T09:00:00Z","answeredAt":"2026-11-25T09:00:00Z"}
    """#
    /// A pack its coach closed, the account of the person who asked deleted since: every optional the contract
    /// names. A coach who is gone takes their packs along, so no pack names a deleted coach.
    static let closedPack = #"""
    {"id":"p3","coachId":"sub-9","coachName":"Marta Kowalska","bookerId":"sub-7","bookerName":"Player",\#
    "bookerDeleted":true,"offer":{"id":"0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d","name":"Private lesson","minutes":60},\#
    "sessions":10,"price":{"amount":400,"currencyCode":"EUR"},"status":"closed","closedBy":"coach","used":10,\#
    "remaining":0,"createdAt":"2026-10-01T09:00:00Z","answeredAt":"2026-10-02T09:00:00Z","closedAt":"2026-11-30T18:00:00Z"}
    """#
    /// A pack the backend ended by itself once every session of it had taken place: closed, with no `closedBy`.
    static let finishedPack = #"""
    {"id":"9ac4e700-0000-4000-8000-000000000004","coachId":"sub-9","coachName":"Marta Kowalska","bookerId":"sub-1",\#
    "bookerName":"Piotr","offer":{"id":"0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d","name":"Private lesson","minutes":60},\#
    "sessions":5,"price":{"amount":210,"currencyCode":"EUR"},"status":"closed","used":5,"remaining":0,\#
    "createdAt":"2026-10-01T09:00:00Z","answeredAt":"2026-10-02T09:00:00Z","closedAt":"2026-12-01T10:00:00Z"}
    """#
    /// `GET /api/me/packs?role=booker`: the packs under `packs`, newest first.
    static let packList = #"{"packs":[\#(pendingPack),\#(activePack)]}"#
    /// A booking taken from a pack of five, as `packId` and `packSessions` say.
    static let bookingFromPack = booking.replacingOccurrences(
        of: #""reviewed":false"#,
        with: #""packId":"9ac4e700-0000-4000-8000-000000000001","packSessions":5,"reviewed":false"#)
}
