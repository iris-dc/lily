import Foundation

/// A plan the store sells: what it costs, how often, and the free trial a new subscriber is offered with it.
nonisolated struct PremiumPlan: Equatable, Identifiable, Sendable {
    /// The store's product id.
    let id: String
    let price: Decimal
    /// The price in the store's own words, in the storefront's currency.
    let displayPrice: String
    /// A month of the plan in the store's own format ("8,33 zł"); the price itself for a monthly plan, `nil` for
    /// a period no month divides.
    let monthlyDisplayPrice: String?
    let period: Period
    /// The free trial this store account may still take with the plan; `nil` without one, or once one was used.
    let trial: Period?

    nonisolated struct Period: Equatable, Sendable {
        nonisolated enum Unit: Equatable, Sendable {
            case day, week, month, year
        }

        let unit: Unit
        let count: Int

        /// The period in whole days; `nil` for one counted in months or years, whose days vary.
        var days: Int? {
            switch unit {
            case .day: count
            case .week: count * AppConfig.Premium.daysPerWeek
            case .month, .year: nil
            }
        }

        /// The period in whole months; `nil` for one counted in days or weeks, which no month divides.
        var months: Int? {
            switch unit {
            case .month: count
            case .year: count * AppConfig.Premium.monthsPerYear
            case .day, .week: nil
            }
        }
    }

    /// What a month of the plan costs.
    var monthlyPrice: Decimal? {
        guard let months = period.months, months > 0 else { return nil }
        return price / Decimal(months)
    }

    /// The whole percent a month of this plan costs less than a month of `other`, rounded down so the claim is never
    /// more than the truth; `nil` when it saves nothing or the two cannot be compared.
    func saving(against other: PremiumPlan) -> Int? {
        guard let own = monthlyPrice, let reference = other.monthlyPrice, reference > 0, own < reference else { return nil }
        var share = (reference - own) / reference * 100
        var whole = Decimal()
        NSDecimalRound(&whole, &share, 0, .down)
        let percent = NSDecimalNumber(decimal: whole).intValue
        return percent > 0 ? percent : nil
    }
}
