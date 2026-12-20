import SwiftUI

extension EnvironmentValues {
    /// Whether a member's mark opens the offer at once rather than its small sheet first: set where the page that
    /// draws the mark already stands in a sheet, since a sheet never presents another.
    @Entry var memberMarkOpensOffer = false
}
