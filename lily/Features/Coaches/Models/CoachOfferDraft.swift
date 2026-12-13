import Foundation

/// One offer as its editor fills it: the name, the length the slider stands on, the price as typed (empty is
/// free), in the currency the coach picks beside it, and the packs it lists. `issues` and `packIssues` mirror the
/// backend's limits, so an offer that passes never earns a 400.
nonisolated struct CoachOfferDraft: Hashable, Sendable {
    enum Issue: CaseIterable, Hashable, Sendable {
        case nameMissing
        case nameTooLong
        /// Text in the price field that is not a number.
        case priceUnreadable
        case priceOutOfRange
    }

    /// Client-chosen for a new offer and kept across edits, so a booking's snapshot still names its offer.
    let id: String
    var name = ""
    var minutes = AppConfig.Coaches.defaultOfferMinutes
    /// What the coach typed into the price field; empty or zero means free.
    var priceText = ""
    var currencyCode: String
    /// Several sessions at one price, each a row of the editor; judged by `packIssues` (`OfferPackDraft.swift`).
    var packs: [OfferPackDraft] = []
    /// The locale the price is typed in and seeded in, so the text and its amount always agree.
    let locale: Locale

    /// A new offer in the user's currency.
    init(currencyCode: String, locale: Locale = AppLocale.locale, id: String = CoachOffer.newID()) {
        self.id = id
        self.currencyCode = currencyCode
        self.locale = locale
    }

    /// A stored offer for an edit: a priced one keeps its currency, a free one takes the user's should a price be added.
    init(offer: CoachOffer, currencyCode: String, locale: Locale = AppLocale.locale) {
        id = offer.id
        name = offer.name
        minutes = offer.minutes
        self.locale = locale
        self.currencyCode = offer.price?.currencyCode ?? currencyCode
        if let price = offer.price, !price.isFree {
            priceText = Price.inputText(price.amount, locale: locale)
        }
        packs = Self.packDrafts(of: offer, locale: locale)
    }

    var trimmedName: String { name.trimmed }
    /// The typed text as an amount; `nil` for an empty or unreadable text.
    var amount: Decimal? { Price.parseAmount(priceText, locale: locale) }
    var isFree: Bool { (amount ?? 0) <= 0 }

    /// Everything that keeps the offer from being saved, in the order the page shows its fields.
    var issues: [Issue] {
        var found: [Issue] = []
        if trimmedName.isEmpty { found.append(.nameMissing) }
        if trimmedName.wireLength > AppConfig.Coaches.offerNameLength.upperBound { found.append(.nameTooLong) }
        if amount == nil, !priceText.trimmed.isEmpty {
            found.append(.priceUnreadable)
        } else if let amount, !Price.isAcceptable(amount: amount) {
            found.append(.priceOutOfRange)
        }
        return found
    }

    /// The offer as it is stored, with its packs; `nil` while something is wrong with it or with them.
    var offer: CoachOffer? {
        guard issues.isEmpty, packIssues.isEmpty else { return nil }
        let price = isFree ? nil : amount.map { Price(amount: $0, currencyCode: currencyCode) }
        return CoachOffer(id: id, name: trimmedName, minutes: clampedMinutes, price: price, packs: storedPacks)
    }

    /// The slider's value: the length on the slider's own steps, whatever was stored.
    var sliderMinutes: Double {
        get { Double(clampedMinutes) }
        set { minutes = Int(newValue.rounded()) }
    }

    /// On the backend's step and inside its range.
    private var clampedMinutes: Int {
        let range = AppConfig.Coaches.offerMinutesRange
        let step = AppConfig.Coaches.offerMinutesStep
        let onStep = Int((Double(minutes) / Double(step)).rounded()) * step
        return min(max(onStep, range.lowerBound), range.upperBound)
    }
}
