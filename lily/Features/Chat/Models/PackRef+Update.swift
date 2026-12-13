import Foundation

/// What the card of a `pack_update` row says, read from the row alone: what happened, the offer and the pack's
/// terms. Where its tap leads is the opener's to say (`PackNoticeOpening.pane(for:)`): it depends on whether the
/// caller is a coach.
nonisolated extension PackRef {
    /// The card's caption, by what happened; `nil` for an update this build cannot name, which is a plain line.
    var updateTitle: String? { event?.title }

    /// Whether the row is a card whose tap lands on the pane its pack stands on: an update this build can name.
    /// One it cannot name leads nowhere, since the build cannot tell where its pack stands after it.
    var leadsToItsPane: Bool { updateTitle != nil }

    /// The offer the pack is of, under the caption; `nil` on a row that names none.
    var offerLine: String? { offerName.nonBlankTrimmed }

    /// "5 sessions for €210": the pack's terms as every screen says them, from what the row names of them;
    /// `nil` on a row that names neither the size nor the price.
    var termsLine: String? { OfferPack.termsLine(sessions: sessions, price: price) }
}
