import SwiftUI

/// What a week of a page of starts holds, one state fading into the next where it stands: the space its starts
/// are awaited in, its grid of starts to pick from, that it has none, or that it could not be read, with the way
/// to try again. Where the page scrolls whole (the accessibility type sizes) the grid carries its legend; where
/// the weeks are pages the legend stands under them, outside what slides.
struct CoachWeekStarts: View {
    let model: any CoachStartsPicking
    let week: WeekSpan
    let state: CoachScheduleState
    /// The chosen start, where it is one of this week's.
    let chosen: Date?
    var carriesLegend = false
    @Environment(\.dynamicTypeSize) private var typeSize

    private typealias Copy = AppBranding.Coaches.Schedule

    private var format: SessionTimeFormat { SessionTimeFormat(calendar: model.calendar) }

    var body: some View {
        content
            .arrivalFade(on: state.phase)
    }

    @ViewBuilder private var content: some View {
        switch state {
        case .loading:
            LoadingSpace()
                .frame(maxWidth: .infinity)
                .padding(.vertical, DesignTokens.Spacing.xxl)
        case .grid(let grid):
            VStack(spacing: DesignTokens.Spacing.md) {
                CoachStartsGrid(grid: grid,
                                chosen: chosen,
                                format: format,
                                listsDays: typeSize.isAccessibilitySize,
                                onSelect: { model.select($0) })
                    .equatable()
                if carriesLegend {
                    CoachStartsLegend(model: model, week: week)
                        .padding(.top, DesignTokens.Spacing.xs)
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
}

/// What a cell's look means on a page of starts and, in a week in which the device's clock is not the coach's,
/// whose clock the times are on.
struct CoachStartsLegend: View {
    let model: any CoachStartsPicking
    let week: WeekSpan

    private typealias Copy = AppBranding.Coaches.Schedule

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            CoachGridLegend(items: [.init(look: .free, title: Copy.free),
                                    .init(look: .taken, title: Copy.taken),
                                    .init(look: .chosen, title: Copy.yourPick)])
            if model.showsOwnZone(in: week) {
                Text(Copy.zoneNote(SessionTimeFormat(calendar: model.calendar).zoneName))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
    }
}
