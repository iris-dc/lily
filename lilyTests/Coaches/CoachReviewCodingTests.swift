import Foundation
import Testing
@testable import lily

/// Who wrote a review, on the wire: nobody's id, and `mine` on the caller's own.
struct CoachReviewCodingTests {
    /// `mine` comes only with the caller's own review, and a backend that has dropped the blank `authorId` key
    /// is read the same.
    @Test func aReviewIsTheCallersOnlyWhenItSaysSo() throws {
        let own = try ContractSamples.decode(CoachReview.self, from: ContractSamples.ownCoachReview)
        let other = try ContractSamples.decode(CoachReview.self, from: ContractSamples.coachReview)
        #expect(own.isMine && own.mine == true && !other.isMine && other.mine == nil)
        #expect(own.id == other.id && own.authorName == other.authorName, "the same review, read by two people")

        for sample in [ContractSamples.ownCoachReview, ContractSamples.coachReview, ContractSamples.bareCoachReview] {
            let without = sample.replacingOccurrences(of: #""authorId":"","#, with: "")
            #expect(!without.contains("authorId"))
            #expect(try ContractSamples.decode(CoachReview.self, from: without)
                == ContractSamples.decode(CoachReview.self, from: sample))
        }
        let named = ContractSamples.coachReview.replacingOccurrences(of: #""authorId":"""#, with: #""authorId":"sub-1""#)
        #expect(try ContractSamples.decode(CoachReview.self, from: named) == other, "an id an older backend sends is not kept")
        #expect(try ContractSamples.jsonObject(of: own)["mine"] as? Bool == true)
        let written = try ContractSamples.jsonObject(of: other)
        #expect(written["mine"] == nil && written["authorId"] == nil, "nothing is written that was not read")
    }
}

extension ContractSamples {
    /// `coachReview` as its author reads it (`ReviewControllerIt.OWN_REVIEW_JSON`). The `authorId` key names nobody
    /// in either shape and is there for the builds that refuse a review without it.
    static let ownCoachReview = coachReview.replacingOccurrences(of: #""2026-12-02T18:30:00Z"}"#,
                                                                 with: #""2026-12-02T18:30:00Z","mine":true}"#)
}
