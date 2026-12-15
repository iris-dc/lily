import Foundation

/// How tall the sheet of a session request stands, as its view asks the system for it. The sheet rests at half
/// where half holds the form, and stands whole once it holds more than half has room for: the choice of a pack,
/// or "Request sent". The heights on offer are settled when the sheet opens and do not change with what it
/// comes to hold; only the one chosen among them does, and a chosen height that moves is a change the system
/// animates, so the sheet grows where it stands. Heights on offer that change under a sheet move it within one
/// frame, which is how a drag that would lower the choice of a pack is answered: the card has no room at half.
/// A drag that leaves "Request sent" below whole ends the page, as Done does; one made while the page cannot
/// close is answered as the pack's is, so the page never rests at half.
nonisolated struct RequestSheetHeight: Equatable, Sendable {
    enum Stand: Hashable, Sendable {
        case half
        case whole
    }

    /// Whole is the one height on offer: the sheet opened with the choice of a pack, whole, not at half and
    /// then up, or a drag tried to lower it while it held that choice or while "Request sent" could not close.
    private(set) var offersWholeAlone: Bool
    /// The sheet stands whole: it held more than half has room for, or the user pulled it up. Their drag back
    /// down lowers the form again.
    private(set) var isWhole: Bool
    /// The sheet holds the choice of a pack right now.
    private var holdsPackChoice: Bool

    init(offersPackChoice: Bool) {
        offersWholeAlone = offersPackChoice
        isWhole = offersPackChoice
        holdsPackChoice = offersPackChoice
    }

    /// Where the sheet rests: half, or whole where half cannot hold the form (the accessibility type sizes, and
    /// a regular width's form sheet, which is shorter than a phone's).
    static func rest(halfHoldsTheForm: Bool) -> Stand {
        halfHoldsTheForm ? .half : .whole
    }

    /// The heights on offer: where the sheet rests, and whole; whole alone for a sheet that offers no other.
    func offered(halfHoldsTheForm: Bool) -> Set<Stand> {
        offersWholeAlone ? [.whole] : [Self.rest(halfHoldsTheForm: halfHoldsTheForm), .whole]
    }

    /// The height the sheet stands at.
    func stand(halfHoldsTheForm: Bool) -> Stand {
        isWhole ? .whole : Self.rest(halfHoldsTheForm: halfHoldsTheForm)
    }

    /// What the sheet holds changed: the choice of a pack, or "Request sent", raises it, and nothing that goes
    /// again (a pack that ended while the sheet was up) lowers it.
    mutating func holds(packChoice: Bool, sent: Bool) {
        holdsPackChoice = packChoice
        if packChoice || sent { isWhole = true }
    }

    /// The user's drag left the sheet at `stand`. Answers whether the drag ends the page: one that leaves
    /// "Request sent" below whole is the close. A drag that is not followed leaves the sheet whole and takes
    /// the lower height off offer from then on: one that would lower the choice of a pack, and one on "Request
    /// sent" while its close is `held` (a first message is on its way), so the sent page never comes to rest
    /// at half. Any other drag is theirs.
    mutating func dragged(to stand: Stand, sent: Bool, held: Bool = false) -> Bool {
        guard stand != .whole else {
            isWhole = true
            return false
        }
        if sent ? held : holdsPackChoice {
            offersWholeAlone = true
            return false
        }
        isWhole = false
        return sent
    }
}
