import Testing
@testable import lily

/// The range a picker is given beside its selection: the form's own, widened to the value the draft holds.
struct ClosedRangeHoldingTests {
    @Test func aValueInsideLeavesTheRangeAsItIs() {
        #expect((2...9).holding(2) == 2...9 && (2...9).holding(5) == 2...9 && (2...9).holding(9) == 2...9)
    }

    @Test func aValueOutsideMovesTheNearerEndToIt() {
        #expect((2...9).holding(-4) == -4...9 && (2...9).holding(40) == 2...40)
        #expect((7...7).holding(7) == 7...7 && (7...7).holding(3) == 3...7)
    }
}
