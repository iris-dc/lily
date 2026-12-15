import Foundation

/// Session packs boundary: asking a coach for a pack, both sides' lists, one pack, and the four writes that
/// follow a request. Every write answers the pack as the backend now holds it, and a repeat of a write that
/// already landed answers it again. Failures arrive as `AppError`, ready for the popup. A session is booked from
/// a pack through the bookings boundary (`BookingRequest.packID`).
protocol PackRepository {
    /// Asks for a pack the coach's offer lists; the answer is pending until the coach answers it. Repeating a
    /// request with the same `clientPackId` and the same details answers the stored pack; other details under
    /// that id, and an id another person holds, are `.packIDReused`; a pack the offer no longer lists, or lists
    /// for sessions of another length, `.offerChanged`; a fourth request waiting `.tooManyPackRequests`; and
    /// one more than `AppConfig.Coaches.maxPackRequestsPerDay` within a day `.rateLimited`.
    func request(_ request: PackRequest) async throws -> SessionPack
    /// The caller's packs on one side, newest first: every request waiting, every approved pack, a request
    /// declined or taken back within `AppConfig.Coaches.requestRetention` and a pack that ended within
    /// `AppConfig.Coaches.bookingsLookback`. None at all on a backend that has no packs yet.
    func packs(as role: BookingRole) async throws -> [SessionPack]
    /// One pack, for its two parties alone and for as long as its list keeps it; throws `.packNotFound`
    /// otherwise.
    func pack(coachID: String, id: String) async throws -> SessionPack
    /// The coach approves a request: sessions can be booked from the pack from then on. A request that is no
    /// longer waiting is `.packNotPending`; the person who asked is told `.notYourPack`.
    func approve(coachID: String, id: String) async throws -> SessionPack
    /// The coach turns a request down.
    func decline(coachID: String, id: String) async throws -> SessionPack
    /// The person who asked takes a request back before it is answered; the coach is told of it. A coach who
    /// tries is refused with `.notYourPack`.
    func cancel(coachID: String, id: String) async throws -> SessionPack
    /// Either side ends an approved pack: no further session is booked from it, and the sessions it has stay as
    /// they are. A pack that is not approved is `.packNotActive`; one the backend ended by itself, because
    /// every session of it took place, is answered again as it stands, closed by nobody.
    func close(coachID: String, id: String) async throws -> SessionPack
}
