import Foundation
import Testing
@testable import lily

/// `GET /api/me/deletion-plan`: the contract's seven advisory counts, decoded as pinned in `ContractSamples`.
struct DeletionPlanTests {
    @Test func theContractsCountsDecode() throws {
        let plan = try ContractSamples.decode(DeletionPlan.self, from: ContractSamples.deletionPlan)
        #expect(plan == DeletionPlan(groupsTransferring: 2,
                                     groupsDeleted: 1,
                                     eventsCancelled: 1,
                                     entriesWithdrawn: 3,
                                     tournamentsCancelled: 0,
                                     bookingsCancelled: 4,
                                     packsClosed: 2))
    }

    /// A backend from before the packs' count answers six: the plan still decodes, with no pack to close.
    @Test func anAnswerWithoutThePacksCountDecodesAsNone() throws {
        let older = """
        {"groupsTransferring": 2, "groupsDeleted": 1, "eventsCancelled": 1, "entriesWithdrawn": 3,\
         "tournamentsCancelled": 0, "bookingsCancelled": 4}
        """
        let plan = try ContractSamples.decode(DeletionPlan.self, from: older)
        #expect(plan.packsClosed == 0 && plan.bookingsCancelled == 4)
    }

    /// A backend from before the coaches answers five counts: the plan still decodes, with no coaching to cancel.
    @Test func anAnswerWithoutTheCoachingCountDecodesAsNone() throws {
        let older = """
        {"groupsTransferring": 2, "groupsDeleted": 1, "eventsCancelled": 1, "entriesWithdrawn": 3, "tournamentsCancelled": 0}
        """
        let plan = try ContractSamples.decode(DeletionPlan.self, from: older)
        #expect(plan.bookingsCancelled == 0 && plan.entriesWithdrawn == 3)
    }

    /// The five older counts stay required: an answer that lost one is no plan.
    @Test func anAnswerWithoutAnOlderCountDoesNotDecode() {
        let broken = #"{"groupsTransferring": 2, "groupsDeleted": 1, "eventsCancelled": 1, "entriesWithdrawn": 3}"#
        #expect(throws: (any Error).self) { try ContractSamples.decode(DeletionPlan.self, from: broken) }
    }

    @Test func thePlanRoundTripsUnderTheWireCoding() throws {
        let plan = DeletionPlan(groupsTransferring: 0,
                                groupsDeleted: 0,
                                eventsCancelled: 0,
                                entriesWithdrawn: 0,
                                tournamentsCancelled: 0,
                                bookingsCancelled: 7,
                                packsClosed: 5)
        let decoded = try APIJSONCoding.makeDecoder().decode(DeletionPlan.self, from: APIJSONCoding.makeEncoder().encode(plan))
        #expect(decoded == plan)
    }
}

/// The delete flow's inverted success check: a 401 or `USER_NOT_FOUND` means the deletion landed.
struct DeletionSettleTests {
    @Test func a401OrUserNotFoundIsLanded() {
        #expect(DeletionSettle.isLanded(.sessionExpired), "any 401 maps to .sessionExpired before the body is read")
        #expect(DeletionSettle.isLanded(.userNotFound))
    }

    @Test func anythingElseIsNotSettled() {
        #expect(!DeletionSettle.isLanded(.network))
        #expect(!DeletionSettle.isLanded(.rateLimited(retryAfter: nil)))
        #expect(!DeletionSettle.isLanded(.accountDeletionFailed))
        #expect(!DeletionSettle.isLanded(.unknown))
    }
}
