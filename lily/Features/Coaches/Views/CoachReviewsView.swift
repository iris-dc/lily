import SwiftUI

/// Every review of a coach, pushed from the page's "See all reviews": the rating's summary, then the reviews,
/// newest first, the next page asked for as the last card shows. Pull-to-refresh starts over, and so does a review
/// posted meanwhile. A long press on a card offers Report.
struct CoachReviewsView: View {
    @State private var viewModel: CoachReviewsViewModel
    /// The review the report sheet is up for.
    @State private var reporting: ReportTarget?
    private let dependencies: AppDependencies

    init(viewModel: CoachReviewsViewModel, dependencies: AppDependencies) {
        _viewModel = State(initialValue: viewModel)
        self.dependencies = dependencies
    }

    var body: some View {
        ContentScreen {
            ScrollView {
                LazyVStack(spacing: DesignTokens.Spacing.md) {
                    CoachRatingSummary(rating: viewModel.coach.rating)
                    ForEach(viewModel.reviews) { review in
                        CoachReviewCard(review: review, onReport: reportAction(for: review))
                            .onAppear {
                                if review.id == viewModel.reviews.last?.id, viewModel.canLoadMore {
                                    Task { await viewModel.loadMore() }
                                }
                            }
                    }
                    if viewModel.isLoadingMore {
                        ProgressView().padding(DesignTokens.Spacing.lg)
                    }
                }
                .padding(DesignTokens.Layout.detailMargin)
                .readableColumn()
            }
            .refreshable { await viewModel.refresh() }
        }
        .navigationTitle(AppBranding.Coaches.Page.reviews)
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
        .task(id: dependencies.coachChanges.version) { await viewModel.refreshIfStale() }
        .sheet(item: $reporting) { target in
            ReportSheet(viewModel: dependencies.makeReportViewModel(for: target, title: AppBranding.Coaches.Review.report),
                        errorCenter: dependencies.errorCenter)
        }
    }

    private func reportAction(for review: CoachReview) -> (() -> Void)? {
        guard viewModel.canReport(review) else { return nil }
        return { reporting = .review(review) }
    }
}
