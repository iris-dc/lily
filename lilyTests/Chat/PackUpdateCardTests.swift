import Foundation
import Testing
@testable import lily

/// What a pack's row tells its card: which side the reader is on, the caption for each event over the offer's
/// name, which is all the card says of who did what, the pack's terms in the words every screen has for them,
/// and which rows are cards that lead to their reader's pane.
@MainActor
struct PackUpdateCardTests {
    private typealias Samples = ContractSamples

    private static let coach = "sub-9"
    private static let booker = "sub-2"
    private static let price = Price(amount: 200, currencyCode: "EUR")

    private func row(_ json: String) throws -> ChatMessage {
        try Samples.decode(ChatMessage.self, from: json)
    }

    private func pack(_ json: String) throws -> PackRef {
        try #require(try row(json).pack)
    }

    /// The reader is the pack's coach exactly when their id is the pack's `coachId`, whoever posted the row and
    /// whatever happened; anyone else, a guest included, reads it from the side of the person who asked.
    @Test func theReaderIsThePacksCoachExactlyWhenTheirIdIsTheCoachs() throws {
        let samples = [Samples.packRequestedRow, Samples.packApprovedRow, Samples.packDeclinedRow, Samples.packCancelledRow,
                       Samples.packClosedRow, Samples.packClosedByBookerRow, Samples.packNewerUpdateRow]
        for json in samples {
            let pack = try pack(json)
            #expect(pack.side(of: Self.coach) == .coach && pack.side(of: Self.booker) == .booker, "\(json)")
            #expect(pack.side(of: "sub-5") == .booker && pack.side(of: nil) == .booker)
        }
        let bare = try pack(Samples.packBareRow)
        #expect(bare.side(of: Self.coach) == .booker, "a row that names no coach places everyone on the side all have")
    }

    /// The caption says what happened and the offer stands under it by its name alone, the same to whoever
    /// posted the row and to the other side: the card has no sentence about who did what.
    @Test func theCardSaysWhatHappenedOverTheOffersName() throws {
        let expected: [(json: String, caption: String)] = [
            (Samples.packRequestedRow, "requested"),
            (Samples.packApprovedRow, "confirmed"),
            (Samples.packDeclinedRow, "declined"),
            (Samples.packCancelledRow, "withdrawn"),
            (Samples.packClosedRow, "closed"),
            (Samples.packClosedByBookerRow, "closed"),
        ]
        for (json, caption) in expected {
            let message = try row(json)
            let pack = try #require(message.pack)
            let title = try #require(pack.updateTitle, "\(json)")
            #expect(title.contains(caption) && message.kind == .packUpdate, "\(title)")
            #expect(pack.offerLine == "Private lesson", "\(json)")
            #expect(!title.contains(message.shownSenderName) && !title.contains("Private lesson"), "the caption names nobody")
        }
    }

    /// A row of someone whose account is gone names them as every row does, never by the placeholder the
    /// backend stored in the name's place; its card says what any card says, and nothing of its sender.
    @Test func aDeletedSendersCardSaysWhatAnyCardSaysAndNeverThePlaceholder() throws {
        let stored = try row(Samples.packApprovedRow)
        #expect(stored.shownSenderName == "Marta")
        let gone = ChatMessage(id: stored.id,
                               groupId: stored.groupId,
                               senderUserId: stored.senderUserId,
                               senderName: "stored placeholder",
                               deleted: true,
                               kind: .packUpdate,
                               sentAt: stored.sentAt,
                               pack: stored.pack)
        #expect(gone.shownSenderName == AppBranding.DeletedUser.name && gone.shownSenderName != gone.senderName)
        let pack = try #require(gone.pack)
        let lines = [pack.updateTitle, pack.offerLine, pack.termsLine].compactMap { $0 }
        #expect(lines.count == 3 && lines[1] == "Private lesson")
        #expect(!lines.contains { $0.contains("placeholder") || $0.contains(AppBranding.DeletedUser.name) })
    }

    /// An update this build cannot name is no card and leads nowhere, and a row that names no offer has no line
    /// to say.
    @Test func anUnknownEventIsNoCardAndARowWithoutItsOfferSaysNoLine() throws {
        let newer = try pack(Samples.packNewerUpdateRow)
        #expect(newer.updateTitle == nil)
        let bare = try pack(Samples.packBareRow)
        #expect(!newer.leadsToItsPane, "where a pack stands after something this build cannot name is not its to say")
        #expect(!bare.leadsToItsPane, "nor after a row that names no event")

        let unnamed = PackRef(packId: "p1", coachId: Self.coach, offerName: "  ", sessions: 5, event: .approved)
        let title = try #require(unnamed.updateTitle)
        #expect(title.contains("confirmed") && unnamed.offerLine == nil)
        #expect(unnamed.termsLine == "5 sessions" && unnamed.leadsToItsPane)
    }

    /// "5 sessions for €200": the pack's terms in the words every screen has for them, the price on one line;
    /// a row that names the size or the price alone says that one.
    @Test func theCardSaysThePacksTermsAsEveryScreenDoes() throws {
        let terms = try #require(try pack(Samples.packRequestedRow).termsLine)
        #expect(terms == "5 sessions for \(Self.price.text.unbroken)" && Self.price.text.contains("200"))
        #expect(terms == OfferPack(sessions: 5, price: Self.price).termsLine, "the words My packs and the coach's card have")
        #expect(PackRef(packId: "p1", sessions: 1).termsLine == "1 session")
        #expect(PackRef(packId: "p1", price: Self.price).termsLine == Self.price.text.unbroken)
        #expect(PackRef(packId: "p1").termsLine == nil)
        #expect(PackRef(packId: "p1", sessions: 10).termsLine == "10 sessions")
    }

    /// Every update this build can name is a card whose tap lands on its reader's pane, an ended pack's too;
    /// the reader's side is the row's to say, the pane the opener's (`PackNoticeOpenerTests`).
    @Test func everyNamedUpdateIsACardThatLeadsToItsReadersPane() throws {
        let named = [Samples.packRequestedRow, Samples.packApprovedRow, Samples.packDeclinedRow, Samples.packCancelledRow,
                     Samples.packClosedRow, Samples.packClosedByBookerRow]
        for json in named {
            let update = try pack(json)
            #expect(update.leadsToItsPane, "\(json)")
        }
        let spy = SpyPackNoticeOpener()
        let approved = try pack(Samples.packApprovedRow)
        #expect(spy.pane(for: approved.side(of: Self.coach)) == .coaching)
        #expect(spy.pane(for: approved.side(of: Self.booker)) == .mySessions)
        spy.callerIsCoach = false
        #expect(spy.pane(for: approved.side(of: Self.coach)) == .mySessions, "a coach whose profile went has no Coaching pane")
    }
}
