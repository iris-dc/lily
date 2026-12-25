import Foundation
import Testing
@testable import lily

/// The day's allowance of new tournaments used up: the backend's 429 with the wait, a state the screen shows.
@MainActor
struct CreateTournamentAllowanceTests {
    private let harness = TournamentHarness()

    /// Shown with the wait as a person plans by it, logged as a warning, nothing looked up, and the draft kept.
    @Test func theDaysAllowanceReachesThePopupAsAWarning() async {
        harness.repository.actionError = AppError.rateLimited(retryAfter: 40_000)
        let viewModel = harness.makeCreateViewModel()
        viewModel.draft.name = "Kickers Cup"
        viewModel.draft.locationName = "Görlitzer Park pitch"
        viewModel.draft.coordinate = AppConfig.Location.mockCenter
        viewModel.draft.spotPickedOnMap = true

        await viewModel.submit()

        #expect(!viewModel.isDone && harness.presentedError == .rateLimited(retryAfter: 40_000))
        #expect(harness.presentedError.map { ErrorMessageMapper.message(for: $0).body }
            == "You've done this as often as you can for now. Try again in about 12 hours.")
        #expect(harness.logs(.warning)
            .filter { $0.hasPrefix("Create failed for tournament \(viewModel.draft.clientId):") }.count == 1)
        #expect(harness.logs(.error).isEmpty && harness.repository.fetchedIDs.isEmpty && viewModel.canSubmit)
    }
}
