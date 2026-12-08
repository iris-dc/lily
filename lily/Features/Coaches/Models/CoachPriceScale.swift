import Foundation

/// What the filter's price slider spans: from the cheapest to the dearest "from" price on the list, in one currency,
/// in steps that keep the stops few. Cut to the list because nothing is ever converted: a fixed range in euros
/// would be useless in złoty. The far end stands for "any price". A cap in force is always on the scale, so the
/// slider can show and move it whatever the list holds; a list at one price runs from nothing up to it.
nonisolated struct CoachPriceScale: Equatable, Sendable {
    let currencyCode: String
    let range: ClosedRange<Double>
    let step: Double

    /// `nil` when there is nothing to span: no coach on the list is priced in `currencyCode` and no cap is set in
    /// it. The row then says so instead of showing a slider that cannot move.
    init?(coaches: [Coach], currencyCode: String, cap: Price? = nil) {
        var amounts = coaches.compactMap { $0.cheapestPrice(in: currencyCode) }
        if let cap, cap.currencyCode == currencyCode, !cap.isFree { amounts.append(cap.amount) }
        guard let dearest = amounts.max(), let cheapest = amounts.min() else { return nil }
        let (lowest, highest) = (cheapest < dearest ? cheapest : 0, dearest)
        let steps = AppConfig.Coaches.Filter.priceSteps
        let fitting = steps.first { Self.stops(from: lowest, to: highest, by: $0) <= AppConfig.Coaches.Filter.maxPriceStops }
        guard let step = fitting ?? steps.last else { return nil }
        self.currencyCode = currencyCode
        self.step = Self.double(step)
        range = Self.double(Self.floor(lowest, to: step))...Self.double(Self.ceiling(highest, to: step))
    }

    /// Where the slider stands for a cap: on the cap within the range, at the far end for none or for one in
    /// another currency.
    func position(of cap: Price?) -> Double {
        guard let cap, cap.currencyCode == currencyCode else { return range.upperBound }
        return min(max(Self.double(cap.amount), range.lowerBound), range.upperBound)
    }

    /// The cap a slider position stands for: none at the far end.
    func cap(at position: Double) -> Price? {
        position >= range.upperBound ? nil : Price(amount: Decimal(position), currencyCode: currencyCode)
    }

    private static func stops(from lowest: Decimal, to highest: Decimal, by step: Decimal) -> Int {
        NSDecimalNumber(decimal: (ceiling(highest, to: step) - floor(lowest, to: step)) / step).intValue
    }

    private static func floor(_ amount: Decimal, to step: Decimal) -> Decimal {
        rounded(amount / step, .down) * step
    }

    private static func ceiling(_ amount: Decimal, to step: Decimal) -> Decimal {
        rounded(amount / step, .up) * step
    }

    private static func rounded(_ value: Decimal, _ mode: NSDecimalNumber.RoundingMode) -> Decimal {
        var value = value
        var result = Decimal()
        NSDecimalRound(&result, &value, 0, mode)
        return result
    }

    private static func double(_ amount: Decimal) -> Double {
        NSDecimalNumber(decimal: amount).doubleValue
    }
}

nonisolated extension Coach {
    /// The coach's lowest price in `currencyCode`, free offers and other currencies aside; `nil` without one.
    func cheapestPrice(in currencyCode: String) -> Decimal? {
        offers.compactMap(\.price).filter { !$0.isFree && $0.currencyCode == currencyCode }.map(\.amount).min()
    }
}
