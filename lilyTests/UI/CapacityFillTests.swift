import Testing
@testable import lily

/// The share a how-full bar fills: a frame's width must never be negative or wider than the bar, whatever count
/// the wire carried.
struct CapacityFillTests {
    @Test func aShareIsHeldBetweenNothingAndTheWholeBar() {
        #expect(CapacityFill.share(0.4) == 0.4)
        #expect(CapacityFill.share(-0.2) == 0)
        #expect(CapacityFill.share(1.7) == 1)
        #expect(CapacityFill.share(.nan) == 0 && CapacityFill.share(.infinity) == 1)
    }
}
