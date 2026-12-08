import SwiftUI

/// The head of a week grid: each day's weekday over its date, above the grid's columns; a day without a single
/// cell is drawn as off. Its own view, so a page can keep it in place while the rows scroll under it. On the
/// coach's own grid a day whose hours are its own carries a dot, and its date opens a menu that resets it.
struct CoachWeekDayHeader: View {
    let grid: WeekGrid
    let format: SessionTimeFormat
    /// Whether the day in this column carries the mark of a changed day.
    var isMarked: (Int) -> Bool = { _ in false }
    /// Resets the day in this column; `nil` on a grid whose days cannot change, which then keeps no room for marks.
    var onReset: ((Int) -> Void)?

    private typealias Copy = AppBranding.Coaches.ScheduleEditor

    @ScaledMetric(relativeTo: .caption2) private var axisWidth = DesignTokens.Layout.slotAxisWidth

    var body: some View {
        HStack(spacing: DesignTokens.Layout.slotGap) {
            Color.clear
                .frame(width: axisWidth, height: 1)
            ForEach(Array(grid.days.enumerated()), id: \.element.id) { index, day in
                column(index, day)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    /// A changed day's date is a menu with the one thing to do about it; any other is its label alone.
    @ViewBuilder
    private func column(_ index: Int, _ day: WeekGrid.Day) -> some View {
        if let onReset, isMarked(index) {
            Menu {
                // The menu may cover the date it was opened from, so it says which day it speaks of.
                Section(format.day(day.start)) {
                    Button(Copy.resetDay, systemImage: DesignTokens.Symbols.resetDay) {
                        onReset(index)
                    }
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachDayReset)
                }
            } label: {
                label(index, day, isMarked: true)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(AppBranding.Groups.caption([format.day(day.start), Copy.changedDay]))
            .accessibilityIdentifier(AccessibilityIdentifiers.coachDay(index))
        } else {
            label(index, day, isMarked: false)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachDay(index))
        }
    }

    private func label(_ index: Int, _ day: WeekGrid.Day, isMarked: Bool) -> some View {
        VStack(spacing: 0) {
            Text(format.weekday(day.start))
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
            Text(format.dayOfMonth(day.start))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(dateStyle(ofDay: index))
            if onReset != nil {
                Circle()
                    .fill(isMarked ? Color.lilyAccent : Color.clear)
                    .frame(width: DesignTokens.Layout.slotDayMark, height: DesignTokens.Layout.slotDayMark)
                    .padding(.top, DesignTokens.Layout.slotLabelInset)
                    .accessibilityHidden(true)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(DesignTokens.Layout.slotLabelMinimumScale)
    }

    /// A day without a single cell is off where the grid only shows what can be booked; on the coach's own grid
    /// every day can be given hours, so none is.
    private func dateStyle(ofDay index: Int) -> AnyShapeStyle {
        onReset != nil || grid.hasCells(onDay: index) ? AnyShapeStyle(Color.lilyInk) : AnyShapeStyle(.secondary)
    }
}
