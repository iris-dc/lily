import Foundation

/// The caller's display name as a screen outside Profile needs it (the become-a-coach flow and the coach profile
/// page, which list the caller under it): what to fill the name field with, and the profile's one write of it, so
/// the profile, its snapshot and whatever reads the name agree.
protocol DisplayNaming: AnyObject {
    /// The name the caller chose; `nil` while it is still the backend's default, or while the profile is unknown.
    var chosenName: String? { get }
    /// Loads the profile for the signed-in user unless it is loaded already.
    func loadIfNeeded() async
    /// The one write of the name; throws what the backend refused, or a lost answer that could not be settled.
    @discardableResult
    func rename(to name: String) async throws -> Profile
    /// The backend answered that the account is still under its default name (`DISPLAY_NAME_REQUIRED`), so a
    /// name held here was stale: the profile says so too from now on, without a read.
    func noteNameIsUnset()
}
