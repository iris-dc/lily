import Foundation
import Testing
@testable import lily

/// What "Get a pack" says once its request is answered: of a request that waits, that it was sent and who
/// approves it; of a pack that turned out to be the caller's already, that they hold it, what it has left, and
/// where its button leads.
@MainActor
struct PackRequestSentPageTests {
    private typealias Copy = AppBranding.Coaches.PlayerPacks

    @Test func aRequestThatWaitsWasSent() {
        let words = PackRequestSentPage.Words(for: .fixture())

        #expect(words.title == AppBranding.Coaches.RequestSent.title && words.done == AppBranding.done)
        #expect(words.caption == Copy.approval("Marta Kowalska"))
    }

    @Test func aPackFoundApprovedIsTheCallersAlready() {
        let words = PackRequestSentPage.Words(for: .active(used: 3))

        #expect(words.title == "You already have this pack" && words.caption == "2 of 5 left")
        #expect(words.done == Copy.sectionTitle, "the button names where it leads: My packs, on My sessions")
    }

    /// A pack with every session taken says so in the words My packs has for it.
    @Test func aPackFoundApprovedWithNothingLeftSaysSoAsMyPacksDoes() {
        let words = PackRequestSentPage.Words(for: .active(used: 5))

        #expect(words.title == Copy.alreadyYours && words.caption == Copy.noneLeft && words.caption == "No sessions left")
    }
}
