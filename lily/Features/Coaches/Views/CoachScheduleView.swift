import SwiftUI

/// The schedule page behind "Book a session": the offer on top, then the week of the device's calendar as a grid of
/// the offer's starts, free ones to choose from and taken ones dim, with the ways to the weeks around it. The pinned
/// bar spells the chosen start and leads on to the request, the page's one sheet. The offer, the week's header and
/// its days stand from the first frame; the starts fade in under them when they answer. The view model decides
/// what is on screen; this draws it and keeps it loaded.
struct CoachScheduleView: View {
    @State private var viewModel: CoachScheduleViewModel
    private let errorCenter: ErrorCenter
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.dismiss) private var dismiss

    private typealias Copy = AppBranding.Coaches.Schedule

    init(viewModel: CoachScheduleViewModel, errorCenter: ErrorCenter) {
        _viewModel = State(initialValue: viewModel)
        self.errorCenter = errorCenter
    }

    private var format: SessionTimeFormat { SessionTimeFormat(calendar: viewModel.calendar) }

    var body: some View {
        @Bindable var viewModel = viewModel
        return ContentScreen {
            layout
                .readableColumn()
        }
        .navigationTitle(Copy.title)
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
        .pinnedBottomBar {
            CoachScheduleBar(start: viewModel.selectedStart, end: viewModel.selectedEnd, format: format) {
                viewModel.beginRequest()
            }
        }
        // Another offer, another week and every change to anything of coaches ask for the starts on screen.
        .task(id: viewModel.loadKey) { await viewModel.load() }
        // Gone, or taking no bookings any more: the coach's page behind says which.
        .onChange(of: viewModel.isClosed) {
            if viewModel.isClosed { dismiss() }
        }
        .sheet(item: $viewModel.request) { request in
            CoachRequestSheet(viewModel: viewModel, request: request, format: format, errorCenter: errorCenter)
        }
    }

    /// The offer, the week's header and the day columns' head stay in place and only the rows scroll, so a start
    /// far down the day still stands under its date. At the accessibility type sizes the head alone would fill
    /// the screen, so there everything scrolls and each day carries its own date.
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
        .refreshable { await viewModel.reload() }
    }

    /// The offer and the week's header.
    private var head: some View {
        VStack(spacing: DesignTokens.Spacing.lg) {
            if let offer = viewModel.offer {
                CoachOfferControl(offers: viewModel.coach.offers, selected: offer) { viewModel.chooseOffer(id: $0) }
            }
            CoachWeekHeader(title: format.week(viewModel.week), onPrevious: previousWeek, onNext: nextWeek)
        }
    }

    /// The day columns' head. The week's days are known before its starts are, so it stands through every state
    /// and nothing under it moves; a day turns on when the answer holds a start on it.
    private var dayHeader: some View {
        CoachWeekDayHeader(grid: headGrid, format: format)
            .animation(.arrival, value: viewModel.state.phase)
    }

    private var headGrid: WeekGrid {
        if case .grid(let grid) = viewModel.state { return grid }
        return WeekGrid(span: viewModel.week)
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

    /// What the week holds, one state fading into the next where it stands.
    private var week: some View {
        weekContent
            .arrivalFade(on: viewModel.state.phase)
    }

    @ViewBuilder private var weekContent: some View {
        switch viewModel.state {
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
                if viewModel.showsOwnZone {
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
                Task { await viewModel.reload() }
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
            let isChosen = viewModel.isSelected(cell)
            Button {
                viewModel.select(cell)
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
        case .closed, .open, .requested, .booked:
            CoachSlotCell(look: .closed)
                .accessibilityHidden(true)
        }
    }

    /// A start as VoiceOver reads its cell: the day and the full time.
    private func spoken(_ start: Date) -> String {
        [format.day(start), format.time(start)].joined(separator: Copy.dayTimeSeparator)
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: false)
    if let marta = coaches[MockCoachFixtures.martaID] {
        NavigationStack {
            CoachScheduleView(viewModel: dependencies.makeCoachScheduleViewModel(for: CoachScheduleDestination(coach: marta)),
                              errorCenter: dependencies.errorCenter)
        }
    }
}
