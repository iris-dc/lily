import Foundation
@testable import lily

/// The profile editor as the suites build it, over the harness's fakes.
extension CoachHarness {
    /// The profile editor over `store`, the harness's names and fakes for the place and the currency.
    func makeEditor(store: any CoachProfileStore,
                    location: FakeLocationService? = nil,
                    geocoder: FakeGeocodingService? = nil,
                    currency: String = "EUR") -> CoachProfileEditor {
        CoachProfileEditor(store: store,
                           names: names,
                           services: .init(location: location ?? FakeLocationService(),
                                           geocoder: geocoder ?? FakeGeocodingService(),
                                           currencyCode: { currency }),
                           errorCenter: errorCenter,
                           logger: logger,
                           timeZone: CoachTime.berlin)
    }

    /// A stored coach as the editor holds it: under the name the profile holds.
    func draft(of coach: Coach) -> CoachDraft {
        var draft = CoachDraft(coach: coach)
        draft.displayName = names.chosenName ?? ""
        return draft
    }
}

/// A `DisplayNaming` in memory: the name the caller chose, what a load brings, the renames asked for and an error
/// to refuse them with.
@MainActor
final class FakeDisplayNames: DisplayNaming {
    var chosenName: String? = TestFixtures.displayName
    /// What the next load answers, for a name that arrives after the screen opened.
    var loadedName: String?
    var renameError: (any Error)?
    private(set) var loadCount = 0
    private(set) var renames: [String] = []
    private(set) var unsetNotes = 0

    func loadIfNeeded() async {
        loadCount += 1
        if let loadedName { chosenName = loadedName }
    }

    func rename(to name: String) async throws -> Profile {
        renames.append(name)
        if let renameError { throw renameError }
        chosenName = name
        return .fixture(displayName: name)
    }

    func noteNameIsUnset() {
        unsetNotes += 1
        chosenName = nil
    }
}
