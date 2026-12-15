import SwiftUI

/// One week of a page of starts, as one of the pager's pages. It reads of the model only what its own week
/// holds and the choice, and hands both to what it draws (`CoachStartsPageContent`), which is drawn again only
/// when either changed. It is Equatable by the model and the week, and wrapped in `equatable()` by the picker:
/// the week on screen changing rebuilds no page, and a week that was read rebuilds its own page alone. Building
/// a grid takes longer than a frame, so the page takes up what was read for its week while the pages stand,
/// never while they move: a week read ahead during a slide is built when the slide has ended, and the slide
/// draws nothing anew.
struct CoachStartsPage: View, Equatable {
    let model: any CoachStartsPicking
    let week: WeekSpan
    private let modelID: ObjectIdentifier
    @Environment(\.weekPagesStand) private var pagesStand
    /// What the page draws: what its week held when the pages last stood.
    @State private var drawn: CoachScheduleState

    init(model: any CoachStartsPicking, week: WeekSpan) {
        self.model = model
        self.week = week
        modelID = ObjectIdentifier(model)
        _drawn = State(initialValue: model.state(of: week))
    }

    nonisolated static func == (lhs: CoachStartsPage, rhs: CoachStartsPage) -> Bool {
        lhs.week == rhs.week && lhs.modelID == rhs.modelID
    }

    var body: some View {
        let held = model.state(of: week)
        CoachStartsPageContent(model: model, week: week, state: drawn, chosen: week.choice(model.selectedStart))
            .equatable()
            .onChange(of: held) { takeUp(held) }
            .onChange(of: pagesStand) { takeUp(held) }
    }

    /// The page draws what its week holds, once the pages stand.
    private func takeUp(_ held: CoachScheduleState) {
        let next = Self.drawing(held, over: drawn, whilePagesMove: !pagesStand.isAtRest)
        if next != drawn { drawn = next }
    }

    /// What a page draws when its week holds `held` and it draws `drawn`: what it draws while the pages move,
    /// what the week holds once they stand.
    nonisolated static func drawing(_ held: CoachScheduleState,
                                    over drawn: CoachScheduleState,
                                    whilePagesMove pagesMove: Bool) -> CoachScheduleState {
        pagesMove ? drawn : held
    }
}

/// What a page of starts draws: the head of the week's day columns in place over its rows, which scroll by
/// themselves under it. The week's days are known before its starts are, so the head stands through every
/// state and nothing under it moves; a day turns on when the answer holds a start on it. Equatable by what it
/// is given: it is drawn again when its week's starts or the choice in them changed, and for nothing else.
struct CoachStartsPageContent: View, Equatable {
    let model: any CoachStartsPicking
    let week: WeekSpan
    let state: CoachScheduleState
    /// The chosen start, where it is one of this week's.
    let chosen: Date?
    private let modelID: ObjectIdentifier

    init(model: any CoachStartsPicking, week: WeekSpan, state: CoachScheduleState, chosen: Date?) {
        self.model = model
        self.week = week
        self.state = state
        self.chosen = chosen
        modelID = ObjectIdentifier(model)
    }

    nonisolated static func == (lhs: CoachStartsPageContent, rhs: CoachStartsPageContent) -> Bool {
        lhs.week == rhs.week && lhs.state == rhs.state && lhs.chosen == rhs.chosen && lhs.modelID == rhs.modelID
    }

    var body: some View {
        VStack(spacing: 0) {
            CoachWeekDayHeader(grid: headGrid, format: SessionTimeFormat(calendar: model.calendar))
                .animation(.arrival, value: state.phase)
                .padding(.horizontal, DesignTokens.Layout.screenMargin)
            CoachStartsRows(onRefresh: { await model.reload() }, content: {
                CoachWeekStarts(model: model, week: week, state: state, chosen: chosen)
            })
        }
    }

    private var headGrid: WeekGrid {
        if case .grid(let grid) = state { return grid }
        return WeekGrid(span: week)
    }
}

/// The rows of a week under the head of its day columns: they scroll by themselves and end in a fade at both
/// edges, never in a cut. The lower fade stands above the page's pinned bar. The upper one is as tall as what
/// has scrolled under the head, up to the lower one's height: at rest nothing is dimmed, and a row on its way
/// under the head, a chosen start among them, fades out.
struct CoachStartsRows<Content: View>: View {
    let onRefresh: () async -> Void
    @ViewBuilder let content: () -> Content
    /// How far the rows have scrolled under the head, up to the fade's height.
    @State private var scrolledUnder: CGFloat = 0

    private var fade: CGFloat { DesignTokens.Layout.pinnedBarFadeHeight }

    var body: some View {
        ScrollView {
            content()
                .padding(.horizontal, DesignTokens.Layout.screenMargin)
                .padding(.top, DesignTokens.Spacing.md)
                // Clear of the lower fade, so the last line is read at full strength.
                .padding(.bottom, DesignTokens.Spacing.lg + fade)
        }
        .refreshable { await onRefresh() }
        .onScrollGeometryChange(for: CGFloat.self,
                                of: { ScrollEdgeFades.top(scrolledBy: $0.contentOffset.y + $0.contentInsets.top, limit: fade) },
                                action: { _, scrolled in scrolledUnder = scrolled })
        .mask { ScrollEdgeFades(top: scrolledUnder, bottom: fade) }
    }
}

/// A mask that lets what scrolls fade out at its upper and lower edge, over the heights it is given.
struct ScrollEdgeFades: View {
    let top: CGFloat
    let bottom: CGFloat

    /// How tall the upper fade stands over rows that have scrolled `offset` under the edge: nothing at rest
    /// and while the rows are pulled down, as much as has scrolled under, and never more than `limit`.
    nonisolated static func top(scrolledBy offset: CGFloat, limit: CGFloat) -> CGFloat {
        min(max(offset, 0), limit)
    }

    var body: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                .frame(height: top)
            Rectangle()
            LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: bottom)
        }
    }
}
