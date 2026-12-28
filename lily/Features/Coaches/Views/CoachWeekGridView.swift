import SwiftUI

/// The week header over a grid: the week's dates between the ways to the week before and the week after, each off
/// where there is no such week to show.
struct CoachWeekHeader: View {
    let title: String
    /// `nil` where the week cannot move that way.
    let onPrevious: (() -> Void)?
    let onNext: (() -> Void)?

    private typealias Copy = AppBranding.Coaches.Schedule

    var body: some View {
        HStack(spacing: DesignTokens.Spacing.md) {
            arrow(DesignTokens.Symbols.chevronBack,
                  label: Copy.previousWeek,
                  identifier: AccessibilityIdentifiers.coachWeekPrevious,
                  action: onPrevious)
            Text(title)
                .font(LilyTheme.Fonts.cardTitle)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachWeekTitle)
            arrow(DesignTokens.Symbols.chevron,
                  label: Copy.nextWeek,
                  identifier: AccessibilityIdentifiers.coachWeekNext,
                  action: onNext)
        }
    }

    private func arrow(_ symbol: String, label: String, identifier: String, action: (() -> Void)?) -> some View {
        Button {
            action?()
        } label: {
            Image(systemName: symbol)
                .fontWeight(.semibold)
        }
        .lilyGlassIconButton(controlSize: .regular)
        .disabled(action == nil)
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier)
    }
}

/// One cell of a week grid: glass with its time when the start is free (or, on the coach's own grid, the half hour
/// open), dim when it is taken, the accent when it is the caller's choice, and a dot where the day has nothing at
/// that time. On the coach's own grid a confirmed session is filled with the accent and a request waiting is glass
/// with an accent outline, each drawn as one block over the half hours it covers; a half hour a proposed new time
/// holds is glass with a dashed accent outline around the mark of a new time. It fills the frame it is given.
struct CoachSlotCell: View {
    enum Look: Hashable {
        case closed
        case free
        case taken
        case chosen
        /// A half hour of a confirmed session; `run` says where in the session it stands.
        case booked(CoachSlotRun)
        /// A half hour of a request waiting for the coach's answer.
        case requested(CoachSlotRun)
        /// A half hour held by a new time proposed for a booking and not answered yet.
        case proposed
    }

    let look: Look
    var label = ""

    private var shape: RoundedRectangle { .rect(cornerRadius: DesignTokens.Layout.slotCornerRadius) }

    var body: some View {
        switch look {
        case .closed:
            Circle()
                .fill(Color.lilyInk.opacity(DesignTokens.Opacity.slotClosedDot))
                .frame(width: DesignTokens.Layout.slotClosedDot, height: DesignTokens.Layout.slotClosedDot)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .free:
            text(color: .lilyInk)
                .lilyGlass(in: shape)
        case .taken:
            text(color: Color.lilyInk.opacity(DesignTokens.Opacity.slotTakenLabel))
                .background(Color.lilyInk.opacity(DesignTokens.Opacity.slotTakenFill), in: shape)
        case .chosen:
            text(color: .white, weight: .bold)
                .background(Color.lilyAccent, in: shape)
        case .booked(let run):
            CoachSlotBlock(run: run, label: label, labelColor: .white) { $0.fill(Color.lilyAccent) }
        case .requested(let run):
            CoachSlotBlock(run: run, label: label, labelColor: .lilyInk) { shape in
                Color.clear
                    .lilyGlass(in: shape)
                    .overlay { shape.strokeBorder(Color.lilyAccent, lineWidth: DesignTokens.Layout.slotOutline) }
            }
        case .proposed:
            proposedMark
        }
    }

    /// The mark of a new time on glass, inside dashes: held, and not agreed yet.
    private var proposedMark: some View {
        Image(systemName: DesignTokens.Symbols.newTime)
            .font(.caption2)
            .foregroundStyle(Color.lilyAccent)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .lilyGlass(in: shape)
            .overlay {
                shape.strokeBorder(Color.lilyAccent,
                                   style: StrokeStyle(lineWidth: DesignTokens.Layout.slotOutline,
                                                      dash: DesignTokens.Layout.slotProposedDash))
            }
            .contentShape(shape)
    }

    /// The label's hour and its minutes.
    private var clockParts: [Substring] {
        label.split(separator: AppBranding.Coaches.Schedule.clockSeparator)
    }

    /// The cell's time on one line while it fits the column; at the larger type sizes, where a seventh of the
    /// width no longer holds "09:30", the hour over the minutes, so a time is never cut to "09:…".
    private func text(color: Color, weight: Font.Weight = .medium) -> some View {
        ViewThatFits(in: .horizontal) {
            Text(label)
                .lineLimit(1)
                .fixedSize()
            VStack(spacing: 0) {
                ForEach(Array(clockParts.enumerated()), id: \.offset) { part in
                    Text(part.element)
                        .lineLimit(1)
                        .minimumScaleFactor(DesignTokens.Layout.slotLabelMinimumScale)
                }
            }
        }
        .font(.caption2.weight(weight))
        .monospacedDigit()
        .foregroundStyle(color)
        .padding(.horizontal, DesignTokens.Layout.slotLabelInset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(shape)
    }
}

/// The rows of a week grid under a `CoachWeekDayHeader`: one per time of day that holds a cell on any of the seven
/// days, the time at the row's edge on the full hours. Where the rows skip hours the grid draws one mark for them
/// (`CoachGridGap`); on the coach's own grid the mark names the hours and a tap draws them (`onExpand`), within
/// `editorRange` also before the first row and after the last. What stands in a cell is the caller's: someone
/// booking draws starts to choose from, a coach their own hours.
struct CoachWeekGridView<Cell: View>: View {
    let grid: WeekGrid
    let format: SessionTimeFormat
    var editorRange: ClosedRange<ClockTime>?
    var onExpand: ((ClosedRange<ClockTime>) -> Void)?
    @ViewBuilder let cell: (_ cell: WeekGrid.Cell, _ day: Int, _ row: ClockTime) -> Cell

    @ScaledMetric(relativeTo: .caption2) private var rowHeight = DesignTokens.Layout.slotRowHeight
    @ScaledMetric(relativeTo: .caption2) private var axisWidth = DesignTokens.Layout.slotAxisWidth

    private var gap: CGFloat { DesignTokens.Layout.slotGap }

    var body: some View {
        VStack(spacing: gap) {
            ForEach(grid.lines(within: editorRange), id: \.self) { line in
                switch line {
                case .row(let row):
                    HStack(spacing: gap) {
                        axis(row)
                        ForEach(grid.days.indices, id: \.self) { day in
                            cell(grid.cell(day: day, row: row), day, row)
                                .frame(maxWidth: .infinity)
                                .frame(height: rowHeight)
                        }
                    }
                case .gap(let range):
                    CoachGridGap(range: range,
                                 format: format,
                                 stepMinutes: grid.stepMinutes,
                                 axisWidth: axisWidth,
                                 onExpand: onExpand.map { expand in { expand(range) } })
                }
            }
        }
    }

    /// The row's time on the full hours and on a time off the half-hour grid; the half hours between stay bare,
    /// their cells say the time.
    private func axis(_ row: ClockTime) -> some View {
        let isBare = row.minute != 0 && row.isOn(step: AppConfig.Coaches.slotStepMinutes)
        return Text(isBare ? "" : format.rowTime(row, on: grid.span.first))
            .font(.caption2)
            .monospacedDigit()
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .minimumScaleFactor(DesignTokens.Layout.slotLabelMinimumScale)
            .frame(width: axisWidth, alignment: .leading)
            .accessibilityHidden(true)
    }
}

/// The week day by day, for the accessibility type sizes, where seven columns leave a time no room: each day that
/// holds a cell under its date, its cells as a wrapping run of chips in the same looks as the grid's.
struct CoachWeekDaysView<Cell: View>: View {
    let grid: WeekGrid
    let format: SessionTimeFormat
    @ViewBuilder let cell: (_ cell: WeekGrid.Cell, _ day: Int, _ row: ClockTime) -> Cell

    @ScaledMetric(relativeTo: .caption2) private var chipHeight = DesignTokens.Layout.slotChipSize.height
    @ScaledMetric(relativeTo: .caption2) private var chipWidth = DesignTokens.Layout.slotChipSize.width

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
            ForEach(Array(grid.days.enumerated()), id: \.element.id) { index, day in
                if grid.hasCells(onDay: index) {
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                        Text(format.day(day.start))
                            .font(LilyTheme.Fonts.itemTitle)
                            .accessibilityAddTraits(.isHeader)
                        FlowLayout {
                            ForEach(grid.rows, id: \.self) { row in
                                let content = grid.cell(day: index, row: row)
                                if content != .closed {
                                    cell(content, index, row)
                                        .frame(width: chipWidth, height: chipHeight)
                                }
                            }
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// What a cell's look means, under the grid.
struct CoachGridLegend: View {
    struct Item: Hashable {
        let look: CoachSlotCell.Look
        let title: String
    }

    let items: [Item]

    var body: some View {
        FlowLayout(spacing: DesignTokens.Spacing.lg, centersRows: true) {
            ForEach(items, id: \.self) { item in
                HStack(spacing: DesignTokens.Spacing.sm) {
                    CoachSlotCell(look: item.look)
                        .frame(width: DesignTokens.Layout.slotLegendSwatch.width,
                               height: DesignTokens.Layout.slotLegendSwatch.height)
                        .accessibilityHidden(true)
                    Text(item.title)
                        .font(LilyTheme.Fonts.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}

#if DEBUG
#Preview {
    let span = WeekSpan(containing: .now, calendar: .current)
    let evening = span.start.addingTimeInterval(16 * .hour)
    let slots = (0..<AppConfig.Coaches.weekLength * 6).map { index in
        let start = evening.addingTimeInterval(TimeInterval(index / 6) * .day + TimeInterval(index % 6) * 30 * .minute)
        return CoachSlot(startsAt: start, free: index.isMultiple(of: 3))
    }
    let format = SessionTimeFormat()
    return ContentScreen {
        VStack(spacing: DesignTokens.Spacing.lg) {
            CoachWeekHeader(title: format.week(span), onPrevious: nil, onNext: {})
            CoachWeekDayHeader(grid: WeekGrid(slots: slots, span: span), format: format)
            CoachWeekGridView(grid: WeekGrid(slots: slots, span: span), format: format) { cell, _, _ in
                CoachSlotCell(look: cell == .closed ? .closed : .free, label: cell.startsAt.map(format.cellTime) ?? "")
            }
            CoachGridLegend(items: [.init(look: .free, title: "Free"), .init(look: .taken, title: "Taken")])
        }
        .padding()
    }
}
#endif
