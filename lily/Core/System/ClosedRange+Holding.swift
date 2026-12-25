import Foundation

nonisolated extension ClosedRange {
    /// The range widened to a value: what a picker is given beside its selection, so its row reads the value the
    /// draft holds and never a bound it was pulled to.
    func holding(_ value: Bound) -> ClosedRange<Bound> {
        Swift.min(lowerBound, value)...Swift.max(upperBound, value)
    }
}
