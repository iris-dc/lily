import Foundation
import Testing
@testable import lily

struct PremiumPlanTests {
    private func plan(_ price: String, _ unit: PremiumPlan.Period.Unit, count: Int = 1) -> PremiumPlan {
        PremiumPlan(id: "p",
                    price: Decimal(string: price) ?? 0,
                    displayPrice: price,
                    monthlyDisplayPrice: nil,
                    period: PremiumPlan.Period(unit: unit, count: count),
                    trial: nil)
    }

    @Test func aPeriodCountsItsMonths() {
        #expect(PremiumPlan.Period(unit: .month, count: 3).months == 3)
        #expect(PremiumPlan.Period(unit: .year, count: 1).months == 12)
        #expect(PremiumPlan.Period(unit: .week, count: 1).months == nil)
        #expect(PremiumPlan.Period(unit: .day, count: 3).months == nil)
    }

    @Test func aYearlyPlanCostsATwelfthByTheMonth() {
        #expect(plan("120", .year).monthlyPrice == 10)
        #expect(plan("19.99", .month).monthlyPrice == Decimal(string: "19.99"))
        #expect(plan("4.99", .week).monthlyPrice == nil)
    }

    /// 149.99 a year is 12.499 a month against 19.99: 37.47 %, claimed as 37.
    @Test func theSavingIsTheWholePercentRoundedDown() {
        #expect(plan("149.99", .year).saving(against: plan("19.99", .month)) == 37)
        #expect(plan("120", .year).saving(against: plan("20", .month)) == 50)
    }

    @Test func aPlanThatSavesNothingClaimsNothing() {
        let monthly = plan("10", .month)
        #expect(plan("120", .year).saving(against: monthly) == nil)
        #expect(plan("130", .year).saving(against: monthly) == nil)
        #expect(monthly.saving(against: plan("5", .week)) == nil)
        // Under one percent is not a saving worth a claim.
        #expect(plan("119.5", .year).saving(against: monthly) == nil)
    }
}
