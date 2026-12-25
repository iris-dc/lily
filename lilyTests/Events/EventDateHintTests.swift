import SwiftUI
import Testing
import UIKit
@testable import lily

/// The hint a game's forms draw for a time past what the backend takes, read off the forms as they stand in a
/// window: the form's game section gains a caption as wide as the sentence's own ink, and the wizard's when step
/// stands taller by the hint's line under its card, with the sentence as its words. A start inside the limit
/// draws neither. The Starts row is read too: it shows the time the draft holds.
@MainActor
struct EventDateHintTests {
    private static let sentence = "Pick a time within the next 2 years"
    private static let locale = Locale(identifier: "en_GB")
    /// How far two readings of the same ink may lie apart, in points: a picture tells half a point.
    private static let tolerance: CGFloat = 2
    private var far: Date { CreateEventHarness.now.addingTimeInterval(1_100 * .day) }
    private var near: Date { CreateEventHarness.now.addingTimeInterval(3 * .day) }

    private func day(_ date: Date) -> String {
        let formatter = DateFormatter()
        (formatter.locale, formatter.dateStyle, formatter.timeStyle) = (Self.locale, .medium, .none)
        return formatter.string(from: date)
    }

    /// The form of a game that lacks nothing but, perhaps, a start the backend takes.
    private func standForm(startingAt start: Date) async throws -> (WindowStand, CreateEventViewModel) {
        let harness = CreateEventHarness()
        harness.completeDraft()
        harness.viewModel.draft.startsAt = start
        let stand = try WindowStand(EventDraftForm(viewModel: harness.viewModel).environment(\.locale, Self.locale))
        await settleOnScreen(until: { !stand.views(UIDatePicker.self).isEmpty })
        return (stand, harness.viewModel)
    }

    /// How wide the ink stands in each thing the list draws between the Starts row and the next section's first
    /// field: the row of the finish time, the game section's footer when it has one, and the header after it.
    private func inksUnderTheStartsRow(in stand: WindowStand) throws -> [CGFloat] {
        let list = try #require(stand.views(UICollectionView.self).first)
        let starts = try #require(stand.views(UIDatePicker.self).first)
        let top = starts.convert(starts.bounds, to: list).maxY
        let fields = stand.views(UITextField.self).map { $0.convert($0.bounds, to: list).minY }.filter { $0 > top }
        let bottom = try #require(fields.min())
        return list.subviews
            .filter { $0.frame.height >= 10 && $0.frame.minY >= top && $0.frame.maxY <= bottom }
            .compactMap { Picture.showing($0)?.inkWidth }
    }

    @Test func theFormDrawsTheHintUnderItsGameSection() async throws {
        let hint = try #require(Picture.drawing(Text(Self.sentence).font(.footnote))).inkWidth
        #expect(hint > 100)

        let (farStand, viewModel) = try await standForm(startingAt: far)
        #expect(viewModel.issues == [.tooFarAhead])
        #expect(AppBranding.Events.Create.message(for: .tooFarAhead) == Self.sentence)
        let drawn = try inksUnderTheStartsRow(in: farStand)
        #expect(drawn.contains { abs($0 - hint) <= Self.tolerance }, "captions \(drawn) wide, the hint's words \(hint)")
        let row = try #require(farStand.views(UIDatePicker.self).first)
        #expect(row.date == far && farStand.texts(under: row).contains(day(far)), "the Starts row shows the start held")

        let (nearStand, valid) = try await standForm(startingAt: near)
        let plain = try inksUnderTheStartsRow(in: nearStand)
        #expect(valid.issues.isEmpty && !plain.contains { abs($0 - hint) <= Self.tolerance }, "captions \(plain) wide")
    }

    /// The wizard's page scrolls; what it holds is read off how tall its content stands: the hint adds its own
    /// line and the gap above it under the card, and its words are the sentence.
    @Test func theWizardsWhenStepDrawsTheHintUnderItsCard() async throws {
        let harness = CreationWizardHarness()
        harness.viewModel.draft.startsAt = near
        let page = NavigationStack {
            EventWhenPage(wizard: harness.model, viewModel: harness.viewModel, onCancel: {})
        }
        let stand = try WindowStand(page.environment(\.locale, Self.locale))
        await settleOnScreen(until: { !stand.views(UIDatePicker.self).isEmpty })
        let row = try #require(stand.views(UIDatePicker.self).first)
        let scroll = try #require(stand.views(UIScrollView.self).first { row.isDescendant(of: $0) })
        let plain = scroll.contentSize.height
        #expect(harness.model.blockingMessage(on: .event(.when)) == nil && plain > 0)

        harness.viewModel.draft.startsAt = far
        #expect(harness.model.blockingMessage(on: .event(.when)) == Self.sentence)
        await settleOnScreen(until: { scroll.contentSize.height != plain })

        let column = scroll.bounds.width - 2 * DesignTokens.Layout.screenMargin
        let hint = UIHostingController(rootView: WizardIssueHint(message: Self.sentence))
            .sizeThatFits(in: CGSize(width: column, height: 10_000)).height
        let grown = scroll.contentSize.height - plain
        #expect(hint > 0 && abs(grown - (hint + DesignTokens.Spacing.lg)) <= 1, "taller by \(grown), the hint is \(hint)")
        #expect(row.date == far && stand.texts(under: row).contains(day(far)), "the Starts row shows the start held")
    }
}
