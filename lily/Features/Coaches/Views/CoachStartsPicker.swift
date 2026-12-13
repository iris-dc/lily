import SwiftUI

/// A week of a coach's starts to pick one from: what the page stands over the grid (the offer being booked, the
/// session being moved), the week of the device's calendar between the ways to the weeks around it, and the grid
/// of starts, free ones to choose from and taken ones dim, with its legend and, where the device's clock is not
/// the coach's, whose clock the times are on. What stands over the grid, the week's header and its days stand
/// from the first frame; the starts fade in under them when they answer. The schedule behind "Book a session"
/// and the page where a session's new time is picked both draw it; the model decides what is on screen.
struct CoachStartsPicker<Top: View>: View {
    let model: any CoachStartsPicking
    /// What the page stands over the week's header.
    @ViewBuilder let top: () -> Top
    @Environment(\.dynamicTypeSize) private var typeSize

    private typealias Copy = AppBranding.Coaches.Schedule

    private var format: SessionTimeFormat { SessionTimeFormat(calendar: model.calendar) }

    var body: some View {
        layout
    }

    /// The page's top, the week's header and the day columns' head stay in place and only the rows scroll, so a
    /// start far down the day still stands under its date. At the accessibility type sizes the head alone would
    /// fill the screen, so there everything scrolls and each day carries its own date.
    @ViewBuilder private var layout: some View {
        if typeSize.isAccessibilitySize {
            scrolling {
                VStack(spacing: DesignTokens.Spacing.lg) {
                    head
                    week
                }
                .padding(.top, DesignTokens.Spacing.sm)
            }
        } else {
            VStack(spacing: DesignTokens.Spacing.md) {
                VStack(spacing: DesignTokens.Spacing.lg) {
                    head
                    dayHeader
                }
                .padding(.horizontal, DesignTokens.Layout.screenMargin)
                .padding(.top, DesignTokens.Spacing.sm)
                scrolling { week }
            }
        }
    }

    private func scrolling(@ViewBuilder _ content: () -> some View) -> some View {
        ScrollView {
            content()
                .padding(.horizontal, DesignTokens.Layout.screenMargin)
                // Clear of the fade the bar's foot begins with, so the last line is read at full strength.
                .padding(.bottom, DesignTokens.Spacing.lg + DesignTokens.Layout.slotBarFade)
        }
        .refreshable { await model.reload() }
    }

    /// The page's top and the week's header.
    private var head: some View {
        VStack(spacing: DesignTokens.Spacing.lg) {
            top()
            CoachWeekHeader(title: format.week(model.week), onPrevious: previousWeek, onNext: nextWeek)
        }
    }

    /// The day columns' head. The week's days are known before its starts are, so it stands through every state
    /// and nothing under it moves; a day turns on when the answer holds a start on it.
    private var dayHeader: some View {
        CoachWeekDayHeader(grid: headGrid, format: format)
            .animation(.arrival, value: model.state.phase)
    }

    private var headGrid: WeekGrid {
        if case .grid(let grid) = model.state { return grid }
        return WeekGrid(span: model.week)
    }

    /// `nil` where there is no such week to show, which turns the arrow off.
    private var previousWeek: (() -> Void)? {
        guard model.canShowPreviousWeek else { return nil }
        return { model.showPreviousWeek() }
    }

    private var nextWeek: (() -> Void)? {
        guard model.canShowNextWeek else { return nil }
        return { model.showNextWeek() }
    }

    /// What the week holds, one state fading into the next where it stands.
    private var week: some View {
        weekContent
            .arrivalFade(on: model.state.phase)
    }

    @ViewBuilder private var weekContent: some View {
        switch model.state {
        case .loading:
            LoadingSpace()
                .frame(maxWidth: .infinity)
                .padding(.vertical, DesignTokens.Spacing.xxl)
        case .grid(let grid):
            VStack(spacing: DesignTokens.Spacing.md) {
                starts(of: grid)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachWeekGrid)
                CoachGridLegend(items: [.init(look: .free, title: Copy.free),
                                        .init(look: .taken, title: Copy.taken),
                                        .init(look: .chosen, title: Copy.yourPick)])
                    .padding(.top, DesignTokens.Spacing.xs)
                if model.showsOwnZone {
                    Text(Copy.zoneNote(format.zoneName))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
        case .empty:
            EmptyStateView(symbolName: DesignTokens.Symbols.game, title: Copy.emptyTitle, message: Copy.emptyMessage)
        case .failed:
            EmptyStateView.loadFailed(title: Copy.loadFailedTitle,
                                      message: AppBranding.Groups.loadFailedMessage,
                                      actionTitle: AppBranding.Groups.tryAgain) {
                Task { await model.reload() }
            }
        }
    }

    /// Seven columns while a time fits a column; day by day at the accessibility type sizes.
    @ViewBuilder
    private func starts(of grid: WeekGrid) -> some View {
        if typeSize.isAccessibilitySize {
            CoachWeekDaysView(grid: grid, format: format) { slot($0, day: $1, row: $2) }
        } else {
            CoachWeekGridView(grid: grid, format: format) { slot($0, day: $1, row: $2) }
        }
    }

    /// A free start is a button that chooses it; a taken one says so and does nothing; the rest is a closed cell.
    @ViewBuilder
    private func slot(_ cell: WeekGrid.Cell, day: Int, row: ClockTime) -> some View {
        switch cell {
        case .free(let start):
            let isChosen = model.isSelected(cell)
            Button {
                model.select(cell)
            } label: {
                CoachSlotCell(look: isChosen ? .chosen : .free, label: format.cellTime(start))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(spoken(start))
            .accessibilityAddTraits(isChosen ? .isSelected : [])
            .accessibilityIdentifier(AccessibilityIdentifiers.coachSlot(day: day, time: row.wireText, isFree: true))
        case .taken(let start):
            CoachSlotCell(look: .taken, label: format.cellTime(start))
                .accessibilityElement()
                .accessibilityLabel(AppBranding.Groups.caption([spoken(start), Copy.taken]))
                .accessibilityIdentifier(AccessibilityIdentifiers.coachSlot(day: day, time: row.wireText, isFree: false))
        case .closed, .open, .requested, .booked, .proposed:
            CoachSlotCell(look: .closed)
                .accessibilityHidden(true)
        }
    }

    /// A start as VoiceOver reads its cell: the day and the full time.
    private func spoken(_ start: Date) -> String {
        [format.day(start), format.time(start)].joined(separator: Copy.dayTimeSeparator)
    }
}
