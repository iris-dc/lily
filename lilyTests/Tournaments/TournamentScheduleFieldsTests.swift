import SwiftUI
import Testing
import UIKit
@testable import lily

/// The tournament form's When rows as they are drawn: each picker's row reads the time the draft holds, whatever
/// range the picker offers. A picker pulls a time outside its range to the nearest end and shows that, without
/// writing it back, so the range each row is given is widened to the time it holds. Read off the rows' own labels
/// in a window, in a locale whose dates are written out.
@MainActor
struct TournamentScheduleFieldsTests {
    private static let locale = Locale(identifier: "en_GB")
    private let harness = TournamentHarness()
    private var now: Date { TournamentHarness.now }

    private func stand(_ viewModel: EditTournamentViewModel) async throws -> WindowStand {
        let fields = Form { TournamentScheduleFields(viewModel: viewModel) }.environment(\.locale, Self.locale)
        let stand = try WindowStand(fields)
        await settleOnScreen(until: { !stand.views(UIDatePicker.self).isEmpty })
        return stand
    }

    /// A date as a picker's row writes it.
    private func day(_ date: Date) -> String {
        let formatter = DateFormatter()
        (formatter.locale, formatter.dateStyle, formatter.timeStyle) = (Self.locale, .medium, .none)
        return formatter.string(from: date)
    }

    /// A tournament stored with a start past the two years the form takes: the row shows that start, the one the
    /// hint under it speaks of, and not the last day the picker offers.
    @Test func aStartStoredBeyondTheWindowIsTheOneTheRowShows() async throws {
        let stored = now.addingTimeInterval(1_100 * .day)
        let viewModel = harness.makeEditViewModel(for: .fixture(startsAt: stored))
        let stand = try await stand(viewModel)
        let row = try #require(stand.views(UIDatePicker.self).first)

        #expect(row.date == stored && viewModel.draft.startsAt == stored)
        #expect(stand.texts(under: row).contains(day(stored)), "the row reads \(stand.texts(under: row))")
        #expect(!stand.texts(under: row).contains(day(viewModel.latestStart)))
        #expect(viewModel.issues.contains(.startsAtTooFar) && day(stored) != day(viewModel.latestStart))
        #expect(row.maximumDate == stored, "the days between the limit and the stored start are offered too")
    }

    /// A tournament that has started keeps its start: the form's row is off and shows the stored start, not today.
    @Test func aStartedTournamentsRowShowsItsStoredStart() async throws {
        let stored = now.addingTimeInterval(-400 * .day)
        let viewModel = harness.makeEditViewModel(for: .fixture(status: .inProgress, startsAt: stored))
        let stand = try await stand(viewModel)
        let row = try #require(stand.views(UIDatePicker.self).first)

        #expect(viewModel.isLocked && !row.isEnabled)
        #expect(row.date == stored && viewModel.draft.startsAt == stored)
        #expect(stand.texts(under: row).contains(day(stored)), "the row reads \(stand.texts(under: row))")
        #expect(!stand.texts(under: row).contains(day(now)) && day(stored) != day(viewModel.earliestStart))
    }

    /// The deadline's row too: a start moved before a set deadline leaves the deadline on its row, under the hint
    /// that says registration closes before the start.
    @Test func aDeadlineLeftBehindTheStartIsTheOneItsRowShows() async throws {
        let start = now.addingTimeInterval(10 * .day)
        let deadline = now.addingTimeInterval(8 * .day)
        let viewModel = harness.makeEditViewModel(for: .fixture(startsAt: start, registrationClosesAt: deadline))
        viewModel.draft.startsAt = now.addingTimeInterval(5 * .day)
        let stand = try await stand(viewModel)
        await settleOnScreen(until: { stand.views(UIDatePicker.self).count == 2 })
        let rows = stand.views(UIDatePicker.self)

        #expect(rows.last?.date == deadline && viewModel.issues.contains(.registrationClosesAfterStart))
        #expect(rows.last.map { stand.texts(under: $0).contains(day(deadline)) } == true)
    }

    /// Inside the window nothing changed: the range is the form's own, and the row shows the start.
    @Test func aStartInsideTheWindowKeepsTheFormsRange() async throws {
        let stored = now.addingTimeInterval(30 * .day)
        let viewModel = harness.makeEditViewModel(for: .fixture(startsAt: stored))
        let stand = try await stand(viewModel)
        let row = try #require(stand.views(UIDatePicker.self).first)

        #expect(row.date == stored && stand.texts(under: row).contains(day(stored)))
        #expect(row.minimumDate == viewModel.earliestStart && row.maximumDate == viewModel.latestStart)
    }
}
