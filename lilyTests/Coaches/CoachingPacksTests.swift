import Foundation
import Testing
@testable import lily

/// The packs asked of a coach as the Coaching pane lays them out: which ones are to answer and in which order,
/// which ones stand under "Packs", and how a row words its pack.
@MainActor
struct CoachingPacksTests {
    private static let own = Coach.fixture(id: TestFixtures.user.id)
    private static let asked = Date(timeIntervalSince1970: 1_799_000_000)

    /// A pack of five lessons asked of the caller's coach `hoursAgo` before the newest.
    private func request(_ id: String, from name: String = "Piotr", hoursAgo: Double = 0) -> SessionPack {
        SessionPack.fixture(id: id,
                            coach: Self.own,
                            bookerId: "u-\(name.lowercased())",
                            bookerName: name,
                            createdAt: Self.asked - hoursAgo * .hour)
    }

    private func approved(_ id: String, from name: String = "Mia", hoursAgo: Double = 0, used: Int = 0) -> SessionPack {
        let asked = request(id, from: name, hoursAgo: hoursAgo)
        return asked.approving(at: asked.createdAt + .hour).counting(used: used)
    }

    /// The store's order is the backend's, the newest first; the one that has waited longest is answered first.
    @Test func theRequestsStandOldestFirstAndTheApprovedPacksAsTheBackendListsThem() {
        let packs = [request("new"), approved("mia"), request("old", from: "Sara", hoursAgo: 5), approved("felix", hoursAgo: 9)]

        let layout = CoachingPacks(packs: packs)

        #expect(layout.requests.map(\.id) == ["old", "new"] && layout.toAnswerCount == 2)
        #expect(layout.held.map(\.id) == ["mia", "felix"])
        #expect(CoachingPacks(packs: []).requests.isEmpty && CoachingPacks(packs: []).toAnswerCount == 0)
    }

    /// A pack that was declined, withdrawn or closed, or stands in a state this build does not know, is neither
    /// to answer nor a pack to book from; one with nothing left stays until it is closed.
    @Test func onlyAWaitingRequestIsToAnswerAndOnlyAnApprovedPackIsHeld() throws {
        let waiting = request("waiting")
        let ended = [waiting.declining(at: Self.asked), waiting.cancelling(at: Self.asked),
                     approved("closed").closing(by: .booker, at: Self.asked)]
        let paused = ContractSamples.pendingPack.replacingOccurrences(of: #""status":"pending""#, with: #""status":"paused""#)
        let odd = try ContractSamples.decode(SessionPack.self, from: paused)
        let usedUp = approved("used-up", used: 5)

        let layout = CoachingPacks(packs: ended + [odd, usedUp])

        #expect(odd.status == .unknown("paused"))
        #expect(layout.requests.isEmpty && layout.toAnswerCount == 0)
        #expect(layout.held.map(\.id) == ["used-up"], "a session cancelled before its start would be back in it")
    }

    @Test func aRowSaysWhoAskedWhichOfferWhatThePackIsAndWhatItHasLeft() {
        let pack = approved("mia", used: 1)
        let row = CoachingPackRow(pack)

        #expect(row.id == "mia" && row.client == SessionCounterpart(id: "u-mia", name: "Mia", isDeleted: false))
        #expect(row.offerLine == "Private lesson · " + CoachOffer.lengthText(minutes: 60).unbroken)
        // The terms in the words every screen has for them, the price on one line.
        #expect(row.terms == "5 sessions for " + OfferPack.fixture().price.text.unbroken)
        #expect(row.terms == pack.terms.termsLine && row.terms == MyPackListing(request("waiting"))?.countLine)
        #expect(row.left == "4 of 5 left" && pack.leftShare == 0.8)
    }

    /// The meter fills with the pack's own share, on either side's card: never past the pack nor below nothing,
    /// whatever the counts say.
    @Test func whatIsLeftIsAShareOfThePack() throws {
        #expect(approved("fresh").leftShare == 1 && request("waiting").leftShare == 1)
        #expect(approved("used-up", used: 5).leftShare == 0)
        let over = approved("over", used: 9)
        #expect(over.leftShare == 0 && CoachingPackRow(over).left == "0 of 5 left")
        #expect(CoachingPackRow(request("waiting")).left == "5 of 5 left")
        let sample = ContractSamples.pendingPack
        let more = sample.replacingOccurrences(of: #""remaining":5"#, with: #""remaining":7"#)
        let fewer = sample.replacingOccurrences(of: #""remaining":5"#, with: #""remaining":-1"#)
        let none = sample.replacingOccurrences(of: #""sessions":5"#, with: #""sessions":0"#)
        #expect(more != sample && fewer != sample && none != sample, "the sample holds the counts this rewrites")
        let past = try ContractSamples.decode(SessionPack.self, from: more)
        let below = try ContractSamples.decode(SessionPack.self, from: fewer)
        let empty = try ContractSamples.decode(SessionPack.self, from: none)
        #expect(past.leftShare == 1, "a count past the pack")
        #expect(below.leftShare == 0, "a count below nothing")
        #expect(empty.leftShare == 0, "a pack of no sessions")
    }

    /// Someone whose account is gone is named as every row names them, and opens no profile.
    @Test func aDeletedClientReadsAsDeleted() throws {
        let gone = try ContractSamples.decode(SessionPack.self, from: ContractSamples.closedPack)

        let client = CoachingPackRow(gone).client

        #expect(client.isDeleted && client.name == Tombstone.displayName("Player", deleted: true) && client.id == "sub-7")
    }
}
