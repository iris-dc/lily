import Foundation
import Testing
@testable import lily

/// The refusals of session packs have words of their own, and the codes that carry them. The copy is pinned by
/// what each sentence must say, not by its wording.
struct PackRefusalCopyTests {
    private func message(_ error: AppError) -> ErrorMessage {
        ErrorMessageMapper.message(for: error)
    }

    /// Whether the body says every part.
    private func body(of error: AppError, says parts: String...) -> Bool {
        parts.allSatisfy { message(error).body.contains($0) }
    }

    @Test func eachPackRefusalSaysWhatHappened() {
        #expect(message(.packNotFound).title.contains("not found") && body(of: .packNotFound, says: "no longer available"))
        #expect(message(.packNotActive).title.contains("not active"))
        #expect(body(of: .packNotActive, says: "not approved yet", "has ended"))
        #expect(message(.packExhausted).title.contains("No sessions left"))
        #expect(body(of: .packExhausted, says: "Every session", "taken", "new pack", "by itself"))
        #expect(message(.packActionFailed).title.contains("update the pack") && body(of: .packActionFailed, says: "try again"))
    }

    /// What holds an offer is a request that waits, and a pack until every session of it took place: one with
    /// none left but a session still ahead holds it too, and the copy must not say otherwise.
    @Test func theOfferRefusalSaysWhatHoldsTheOffer() {
        #expect(message(.offerHasPacks).title.contains("has packs"))
        #expect(body(of: .offerHasPacks, says: "asked for a pack", "not all taken place", "Answer or close", "change its length"))
        #expect(!body(of: .offerHasPacks, says: "sessions left"))
    }

    /// The other side's write on a pack says who may do what, and is not worded as a booking's.
    @Test func theOtherSidesWriteHasThePacksOwnWords() {
        #expect(body(of: .notYourPack, says: "Only the coach can answer", "only the person who asked can withdraw"))
        #expect(message(.notYourPack) != message(.notYourBooking) && !message(.notYourPack).title.contains("booking"))
        #expect(!body(of: .notYourPack, says: "booked"))
    }

    /// A request that is no longer waiting, and one sent twice, read as their booking counterparts do, with the
    /// pack named where the booking was.
    @Test func whatReadsAsABookingDoesKeepsItsWords() {
        #expect(message(.packNotPending) == message(.bookingNotPending))
        #expect(message(.packIDReused).title == message(.bookingAlreadyRequested).title)
        #expect(body(of: .packIDReused, says: "earlier request for this pack", "went through", "My sessions"))
        #expect(message(.tooManyPackRequests).title == message(.bookingLimit).title)
    }

    /// The cap is named from the configuration, so the copy never disagrees with what is refused.
    @Test func theCapOfWaitingRequestsIsNamedFromTheConfiguration() {
        let limit = AppConfig.Coaches.pendingPacksLimit
        #expect(limit == 3 && body(of: .tooManyPackRequests, says: "at most \(limit) pack requests waiting", "Withdraw one"))
        #expect(AppConfig.Coaches.packsPerOffer == 3 && AppConfig.Coaches.packSessionsRange == 2...20)
        #expect(AppConfig.Coaches.maxPackRequestsPerDay == 5)
    }

    @Test func noPackErrorReadsTheGenericCopy() {
        let errors: [AppError] = [.offerHasPacks, .packNotFound, .packNotPending, .packNotActive, .packExhausted, .packIDReused,
                                  .tooManyPackRequests, .packActionFailed, .notYourPack]
        for error in errors {
            #expect(message(error) != ErrorMessageMapper.unknownMessage, "\(error)")
        }
        #expect(Set(errors.map { message($0).body }).count == errors.count, "each says its own thing")
    }

    @Test func theSevenCodesBecomeTheirErrorsOnAnyRoute() {
        let codes: [(code: String, expected: AppError)] = [
            ("OFFER_HAS_PACKS", .offerHasPacks), ("PACK_NOT_FOUND", .packNotFound), ("PACK_NOT_PENDING", .packNotPending),
            ("PACK_NOT_ACTIVE", .packNotActive), ("PACK_EXHAUSTED", .packExhausted), ("PACK_ID_REUSED", .packIDReused),
            ("TOO_MANY_PACK_REQUESTS", .tooManyPackRequests),
        ]
        for (code, expected) in codes {
            let refusal = APIError.http(status: 409, body: APIErrorBody(code: code, message: "m"))
            #expect(refusal.appError(fallback: .packActionFailed) == expected, "\(code)")
            #expect(BackendErrorCode(rawValue: code)?.appError == expected, "\(code)")
        }
        let unnamed = APIError.http(status: 500, body: APIErrorBody(code: "INTERNAL_ERROR", message: "m"))
        #expect(unnamed.appError(fallback: .packActionFailed) == .packActionFailed)
    }

    /// The paths and the query the packs' routes are asked under.
    @Test func thePathsAreTheContracts() {
        let paths = AppConfig.API.Paths.self
        #expect(paths.myPacks == "/api/me/packs" && paths.coachPacks(coachID: "c1") == "/api/coaches/c1/packs")
        #expect(paths.coachPack(coachID: "c1", id: "p1") == "/api/coaches/c1/packs/p1")
        #expect(paths.coachPackApprove(coachID: "c1", id: "p1") == "/api/coaches/c1/packs/p1/approve")
        #expect(paths.coachPackDecline(coachID: "c1", id: "p1") == "/api/coaches/c1/packs/p1/decline")
        #expect(paths.coachPackCancel(coachID: "c1", id: "p1") == "/api/coaches/c1/packs/p1/cancel")
        #expect(paths.coachPackClose(coachID: "c1", id: "p1") == "/api/coaches/c1/packs/p1/close")
    }
}
