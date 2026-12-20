import Foundation
import Testing
@testable import lily

/// For whom a subscriber's chip is a way to the offer.
struct MemberMarkDoorTests {
    private let member = PremiumState.premium(until: PremiumSamples.later)

    @Test func aSignedInCallerWhoIsNoMemberIsLedToTheOffer() {
        #expect(MemberMarkDoor.isOpen(isSelf: false, isSignedIn: true, viewer: PremiumState.none))
        #expect(MemberMarkDoor.isOpen(isSelf: false, isSignedIn: true, viewer: .lapsed(at: PremiumSamples.now)))
    }

    @Test func aMemberTheirOwnProfileAndAGuestSeeOnlyAMark() {
        #expect(!MemberMarkDoor.isOpen(isSelf: false, isSignedIn: true, viewer: member))
        #expect(!MemberMarkDoor.isOpen(isSelf: true, isSignedIn: true, viewer: PremiumState.none))
        #expect(!MemberMarkDoor.isOpen(isSelf: false, isSignedIn: false, viewer: PremiumState.none))
    }

    /// Until the backend has answered, nobody is offered what they may already have.
    @Test func aCallerTheBackendHasNotAnsweredForSeesOnlyAMark() {
        #expect(!MemberMarkDoor.isOpen(isSelf: false, isSignedIn: true, viewer: nil))
    }
}
