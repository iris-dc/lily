import SwiftUI

/// The coach's schedule page. On top "General availability": the weekly rules as rows, each opening its editor,
/// and the way to add one; a rule saved or deleted is stored at once. Under it "Single days": one week of the
/// device's calendar as a grid of half hours, open ones glass and closed ones empty, a tap opening or closing
/// that half hour on its date; a confirmed session is filled with the client's initials over its length, a
/// request waiting is outlined and leads to the Coaching pane, and so does a half hour a proposed new time holds,
/// which is dashed around the mark of a new time. A date with hours of its own carries a dot, and its
/// date opens the way back to the general hours. The week's header stays in place while the rows scroll; it
/// names the week's days from the first frame, and the hours fade in under it when the week answers.
struct CoachingScheduleView: View {
    @State private var viewModel: CoachingScheduleViewModel
    private let store: any CoachProfileStore

    private typealias Copy = AppBranding.Coaches.ScheduleEditor
    private typealias Hours = AppBranding.Coaches.Hours

    init(viewModel: CoachingScheduleViewModel, store: any CoachProfileStore) {
        _viewModel = State(initialValue: viewModel)
        self.store = store
    }

    private var format: SessionTimeFormat { SessionTimeFormat(calendar: viewModel.calendar) }
    private var rules: [WeeklyHours] { store.coach?.weeklyHours ?? [] }

    var body: some View {
        ContentScreen {
            ScrollView {
                // The week's header stays in place while the rows scroll under it, so a half hour far down the
                // day still stands under its date.
                LazyVStack(alignment: .leading, spacing: DesignTokens.Spacing.lg, pinnedViews: [.sectionHeaders]) {
                    general
                    singleDays
                    Section {
                        week
                            .arrivalFade(on: viewModel.state.phase)
                    } header: {
                        weekHead
                    }
                }
                .padding(.horizontal, DesignTokens.Layout.screenMargin)
                .padding(.top, DesignTokens.Spacing.sm)
                .padding(.bottom, DesignTokens.Spacing.xxl)
                .readableColumn()
            }
            .refreshable { await viewModel.reload() }
        }
        .navigationTitle(AppBranding.Coaches.Dashboard.schedule)
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
        // Another week and every change to anything of coaches (a rule saved here included) ask for the week on screen.
        .task(id: viewModel.loadKey) { await viewModel.load() }
    }

    private var general: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            heading(Hours.title, caption: Hours.caption)
            CoachRulesList(rules: rules, canAdd: rules.hasRoom) {
                CoachRuleRoute(index: $0)
            }
        }
    }

    private var singleDays: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            heading(Copy.weekTitle, caption: Copy.weekCaption)
            CoachGridLegend(items: [.init(look: .free, title: Copy.open),
                                    .init(look: .booked(.first(span: 1)), title: Copy.booked),
                                    .init(look: .requested(.first(span: 1)), title: Copy.requested),
                                    .init(look: .proposed, title: Copy.proposed)])
        }
    }

    private func heading(_ title: String, caption: String) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Text(title)
                .font(LilyTheme.Fonts.sectionTitle)
                .accessibilityAddTraits(.isHeader)
            Text(caption)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// The week between its two arrows over the day columns' head, on one glass plate as wide as the cards above
    /// it. The grid's rows are inset as the plate's content is, so the head stands exactly over the grid's columns
    /// and the rows pass under it.
    private var weekHead: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            CoachWeekHeader(title: format.week(viewModel.week), onPrevious: previousWeek, onNext: nextWeek)
            // The week's days are known before its hours are; the marks of changed days come with the answer, on
            // the clock the hours under them fade in on.
            CoachWeekDayHeader(grid: viewModel.grid ?? WeekGrid(span: viewModel.week),
                               format: format,
                               isMarked: { viewModel.isChanged(day: $0) },
                               onReset: { day in Task { await viewModel.resetDay(day) } })
                .animation(.arrival, value: viewModel.state.phase)
            if viewModel.hitStretchLimit {
                ValidationHint(Copy.tooManyStretches)
                    .font(LilyTheme.Fonts.caption)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(DesignTokens.Spacing.sm)
        .background {
            Color.clear
                .lilyGlass(in: .rect(cornerRadius: DesignTokens.Radius.md))
        }
        // The plate is the chart's head: it follows the type size as far as the grid does, and no further.
        .dynamicTypeSize(...DesignTokens.Layout.slotGridLargestType)
    }

    /// `nil` where there is no such week to show, which turns the arrow off.
    private var previousWeek: (() -> Void)? {
        guard viewModel.canShowPreviousWeek else { return nil }
        return { viewModel.showPreviousWeek() }
    }

    private var nextWeek: (() -> Void)? {
        guard viewModel.canShowNextWeek else { return nil }
        return { viewModel.showNextWeek() }
    }

    @ViewBuilder private var week: some View {
        switch viewModel.state {
        case .loading, .empty:
            LoadingSpace()
                .frame(maxWidth: .infinity)
                .padding(.vertical, DesignTokens.Spacing.xxl)
        case .grid(let grid):
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                CoachWeekGridView(grid: grid,
                                  format: format,
                                  editorRange: AppConfig.Coaches.scheduleEditorRows,
                                  onExpand: { viewModel.expand($0) },
                                  cell: { cell($0, day: $1, row: $2) })
                    .dynamicTypeSize(...DesignTokens.Layout.slotGridLargestType)
                    .padding(.horizontal, DesignTokens.Spacing.sm)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachHoursGrid)
                Text(Copy.bookingsFootnote)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        case .failed:
            EmptyStateView.loadFailed(title: ErrorMessageMapper.message(for: .scheduleUnavailable).title,
                                      message: AppBranding.Groups.loadFailedMessage,
                                      actionTitle: AppBranding.Groups.tryAgain) {
                Task { await viewModel.reload() }
            }
        }
    }

    /// What stands in a cell: an open or a closed half hour that can still change is a button that toggles it; a
    /// request is a button that leads to it, and a half hour a proposed time holds one that leads to the booking
    /// it is proposed for; a confirmed session and anything of the past only show.
    @ViewBuilder
    private func cell(_ cell: WeekGrid.Cell, day: Int, row: ClockTime) -> some View {
        switch cell {
        case .open(let start):
            hours(isOpen: true, start: start, day: day, row: row)
        case .closed:
            hours(isOpen: false, start: nil, day: day, row: row)
        case .requested(let booking, let start):
            Button {
                Task { await viewModel.tap(day: day, row: row) }
            } label: {
                block(CoachSlotCell.Look.requested, of: booking, at: start)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(spoken(start, booking.shownBookerName, Copy.requested))
            .accessibilityIdentifier(identifier("requested", day, row))
        case .booked(let booking, let start):
            block(CoachSlotCell.Look.booked, of: booking, at: start)
                .accessibilityElement()
                .accessibilityLabel(spoken(start, booking.shownBookerName, Copy.booked))
                .accessibilityIdentifier(identifier("booked", day, row))
        case .proposed(let booking, let start):
            Button {
                Task { await viewModel.tap(day: day, row: row) }
            } label: {
                CoachSlotCell(look: .proposed)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(spoken(start, booking.shownBookerName, Copy.proposed))
            .accessibilityIdentifier(identifier("proposed", day, row))
        case .free, .taken:
            CoachSlotCell(look: .closed)
                .accessibilityHidden(true)
        }
    }

    /// An open half hour is glass with its time, a closed one the grid's dot; one that can no longer change is
    /// drawn dim, or left out of the accessibility tree where it is closed.
    @ViewBuilder
    private func hours(isOpen: Bool, start: Date?, day: Int, row: ClockTime) -> some View {
        let label = start.map(format.cellTime) ?? ""
        if viewModel.canToggle(day: day, row: row) {
            Button {
                Task { await viewModel.tap(day: day, row: row) }
            } label: {
                CoachSlotCell(look: isOpen ? .free : .closed, label: label)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(spoken(start ?? viewModel.grid?.instant(day: day, row: row), isOpen ? Copy.open : Copy.closed))
            .accessibilityIdentifier(identifier(isOpen ? "open" : "closed", day, row))
        } else if isOpen {
            CoachSlotCell(look: .taken, label: label)
                .accessibilityHidden(true)
        } else {
            CoachSlotCell(look: .closed)
                .accessibilityHidden(true)
        }
    }

    /// One half hour of a booking: its first cell draws the whole block with the client's initials, the rest
    /// only take the touch.
    private func block(_ look: (CoachSlotRun) -> CoachSlotCell.Look, of booking: Booking, at start: Date) -> some View {
        let run = CoachSlotRun(start: start, from: booking.startsAt, to: booking.endsAt)
        return CoachSlotCell(look: look(run), label: booking.shownBookerName.initials)
    }

    /// A cell as VoiceOver reads it: the day and the time, then what stands there.
    private func spoken(_ start: Date?, _ parts: String...) -> String {
        let separator = AppBranding.Coaches.Schedule.dayTimeSeparator
        let when = start.map { [format.day($0), format.time($0)].joined(separator: separator) }
        return AppBranding.Groups.caption([when].compactMap { $0 } + parts)
    }

    private func identifier(_ state: String, _ day: Int, _ row: ClockTime) -> String {
        AccessibilityIdentifiers.coachHours(state, day: day, time: row.wireText)
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        CoachingScheduleView(viewModel: dependencies.makeCoachingScheduleViewModel(), store: dependencies.myCoach)
    }
}
