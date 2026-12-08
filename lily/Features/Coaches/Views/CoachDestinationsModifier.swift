import SwiftUI

/// The coach destinations a `NavigationStack` root registers: a coach's page, the list of all their reviews, the
/// schedule the page leads on to, and the coach's own pages (schedule, offers, profile, and the editors of an offer
/// and of a rule). Each is built only while the Coaches path holds pages (`StackPage`): a landing replaces the
/// stack, and the new one is asked once for the page the old one had on top.
private struct CoachDestinations: ViewModifier {
    let dependencies: AppDependencies

    func body(content: Content) -> some View {
        content
            .navigationDestination(for: CoachDestination.self) { destination in
                page {
                    CoachPageView(viewModel: dependencies.makeCoachPageViewModel(for: destination),
                                  dependencies: dependencies)
                }
            }
            .navigationDestination(for: CoachReviewsDestination.self) { destination in
                page {
                    CoachReviewsView(viewModel: dependencies.makeCoachReviewsViewModel(for: destination),
                                     dependencies: dependencies)
                }
            }
            .navigationDestination(for: CoachScheduleDestination.self) { destination in
                page {
                    CoachScheduleView(viewModel: dependencies.makeCoachScheduleViewModel(for: destination),
                                      errorCenter: dependencies.errorCenter)
                }
            }
            .navigationDestination(for: CoachingDestination.self) { destination in
                page { coachingPage(destination) }
            }
            .navigationDestination(for: CoachOfferRoute.self) { route in
                page { CoachingOfferEditor(route: route, dependencies: dependencies) }
            }
            .navigationDestination(for: CoachRuleRoute.self) { route in
                page { CoachingRuleEditor(route: route, dependencies: dependencies) }
            }
    }

    private func page(@ViewBuilder _ page: @escaping () -> some View) -> some View {
        StackPage(pathHoldsPages: { [navigation = dependencies.navigation] in !navigation.coachesPath.isEmpty },
                  page: page)
    }
}

extension CoachDestinations {
    /// The coach's own pages behind the Coaching pane's link rows.
    @ViewBuilder
    fileprivate func coachingPage(_ destination: CoachingDestination) -> some View {
        switch destination {
        case .schedule:
            CoachingScheduleView(viewModel: dependencies.makeCoachingScheduleViewModel(), store: dependencies.myCoach)
        case .offers:
            CoachingOffersView(store: dependencies.myCoach)
        case .profile:
            CoachingProfileView(dependencies: dependencies)
        }
    }
}

extension View {
    /// On a stack's root, so the coach screens can be pushed there by value.
    func coachDestinations(dependencies: AppDependencies) -> some View {
        modifier(CoachDestinations(dependencies: dependencies))
    }
}
