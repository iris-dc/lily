import SwiftUI

/// The weeks of a coach's starts to pick one from: what the page stands over the grid (the offer being booked,
/// the session being moved), the week of the device's calendar between the ways to the weeks around it, and the
/// grid of starts, free ones to choose from and taken ones dim, with its legend and, where the device's clock is
/// not the coach's, whose clock the times are on. The weeks lie side by side as pages (`CoachWeekPager`): an
/// arrow slides the next one in, a sideways drag on the grid carries it, and the header's dates follow the week
/// on screen. What stands over the grid, the week's header and the legend stand still: only a week's days and
/// starts slide (`CoachStartsPage`), and its starts fade in under its days when they answer. The rows end in a
/// fade above the legend and under the head of the day columns, so no start is cut by an edge. A move rebuilds
/// no page: each page reads its own week and is drawn again only when that week's starts or the choice in it
/// change. The schedule behind "Book a session" and the page where a session's new time is picked both draw
/// it; the model decides what is on screen.
struct CoachStartsPicker<Top: View>: View {
    let model: any CoachStartsPicking
    /// What the page stands over the week's header.
    @ViewBuilder let top: () -> Top
    @Environment(\.dynamicTypeSize) private var typeSize

    private var format: SessionTimeFormat { SessionTimeFormat(calendar: model.calendar) }

    var body: some View {
        layout
    }

    /// The page's top, the week's header and the legend stay in place; between them the weeks page sideways,
    /// each with the head of its day columns in place over rows that scroll, so a start far down the day still
    /// stands under its date. At the accessibility type sizes the head alone would fill the screen, so there
    /// everything scrolls as one page, each day carries its own date, the legend ends the page, and another
    /// week takes the place of the one on screen where it stands: a page that scrolls whole has no room of its
    /// own for weeks to slide through.
    @ViewBuilder private var layout: some View {
        if typeSize.isAccessibilitySize {
            ScrollView {
                VStack(spacing: DesignTokens.Spacing.lg) {
                    head
                    CoachWeekStarts(model: model,
                                    week: model.week,
                                    state: model.state(of: model.week),
                                    chosen: model.week.choice(model.selectedStart),
                                    carriesLegend: true)
                }
                .padding(.top, DesignTokens.Spacing.sm)
                .padding(.horizontal, DesignTokens.Layout.screenMargin)
                // Clear of the fade the page ends in above the bar, so the last line is read at full strength.
                .padding(.bottom, DesignTokens.Spacing.lg + DesignTokens.Layout.pinnedBarFadeHeight)
            }
            .refreshable { await model.reload() }
            // The mask reaches under the navigation bar, where the page scrolls on; only its bottom edge fades.
            .mask { BottomEdgeFade().ignoresSafeArea(edges: .top) }
        } else {
            VStack(spacing: DesignTokens.Spacing.lg) {
                head
                    .padding(.horizontal, DesignTokens.Layout.screenMargin)
                CoachWeekPager(weeks: model.weeks, shown: model.week, onShow: { model.show($0) }, page: { week in
                    CoachStartsPage(model: model, week: week)
                        .equatable()
                })
                legend
                    .padding(.horizontal, DesignTokens.Layout.screenMargin)
            }
            .padding(.top, DesignTokens.Spacing.sm)
            .padding(.bottom, DesignTokens.Spacing.sm)
        }
    }

    /// The page's top and the week's header.
    private var head: some View {
        VStack(spacing: DesignTokens.Spacing.lg) {
            top()
            CoachWeekHeader(title: format.week(model.week), onPrevious: previousWeek, onNext: nextWeek)
        }
    }

    /// What a cell's look means, for the week on screen and only while it holds starts. It keeps its room
    /// through every state, so the pages over it never change height as the weeks turn.
    private var legend: some View {
        let shows = model.state(of: model.week).phase == .grid
        return CoachStartsLegend(model: model, week: model.week)
            .opacity(shows ? 1 : 0)
            .animation(.arrival, value: shows)
            .accessibilityHidden(!shows)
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
}
