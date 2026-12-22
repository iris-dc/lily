import SwiftUI

/// The coach destinations a `NavigationStack` root registers: a coach's page, the list of all their reviews, the
/// schedule the page leads on to, a session's own page with the page where its new time is picked, and the
/// coach's own pages (schedule, offers, profile, and the editors of an offer and of a rule). Each is built only
/// for an entry the Coaches path holds (`StackPage`): a landing replaces the stack, and the new one is asked once
/// for the page the old one had on top, which is not built, whether the landing left the path empty or with its
/// one page.
private struct CoachDestinations: ViewModifier {
    let dependencies: AppDependencies

    func body(content: Content) -> some View {
        content
            .navigationDestination(for: CoachDestination.self) { destination in
                page(destination) {
                    CoachPageView(viewModel: dependencies.makeCoachPageViewModel(for: destination),
                                  dependencies: dependencies)
                }
            }
            .navigationDestination(for: CoachReviewsDestination.self) { destination in
                page(destination) {
                    CoachReviewsView(viewModel: dependencies.makeCoachReviewsViewModel(for: destination),
                                     dependencies: dependencies)
                }
            }
            .navigationDestination(for: CoachScheduleDestination.self) { destination in
                page(destination) { CoachScheduleView(viewModel: dependencies.makeCoachScheduleViewModel(for: destination)) }
            }
            .navigationDestination(for: SessionDestination.self) { destination in
                page(destination) {
                    SessionPageView(viewModel: dependencies.makeSessionPageViewModel(for: destination),
                                    dependencies: dependencies)
                }
            }
            .navigationDestination(for: NewTimeDestination.self) { destination in
                page(destination) {
                    NewTimeView(viewModel: dependencies.makeNewTimeViewModel(for: destination))
                }
            }
            .navigationDestination(for: CoachingDestination.self) { destination in
                page(destination) { coachingPage(destination) }
            }
            .navigationDestination(for: CoachPhotoStep.self) { step in
                page(step) { photoPage(step) }
            }
            .navigationDestination(for: CoachOfferRoute.self) { route in
                page(route) { CoachingOfferEditor(route: route, dependencies: dependencies) }
            }
            .navigationDestination(for: CoachRuleRoute.self) { route in
                page(route) { CoachingRuleEditor(route: route, dependencies: dependencies) }
            }
    }

    /// The page of `destination`, built only while the Coaches path holds it.
    private func page(_ destination: some Hashable, @ViewBuilder _ page: @escaping () -> some View) -> some View {
        StackPage(destination: AnyHashable(destination),
                  path: { [navigation = dependencies.navigation] in navigation.coachesPagePath },
                  page: page)
    }
}

extension CoachDestinations {
    /// The coach's own pages behind the Coaching pane's chips.
    @ViewBuilder
    fileprivate func coachingPage(_ destination: CoachingDestination) -> some View {
        switch destination {
        case .schedule:
            CoachingScheduleView(viewModel: dependencies.makeCoachingScheduleViewModel(), store: dependencies.myCoach)
        case .offers:
            CoachingOffersView(store: dependencies.myCoach)
        case .profile:
            CoachingProfileView(dependencies: dependencies)
        case .photos:
            CoachPhotosScreen(model: dependencies.coachPhotos) { [navigation = dependencies.navigation] step in
                navigation.coachesPath.append(step)
            }
        }
    }

    /// The library or the camera over the photos page: what is picked goes to the page's model and the page
    /// comes back, where the upload is seen.
    fileprivate func photoPage(_ step: CoachPhotoStep) -> some View {
        CoachPhotoSourcePage(step: step, model: dependencies.coachPhotos, navigation: dependencies.navigation)
    }
}

extension View {
    /// On a stack's root, so the coach screens can be pushed there by value.
    func coachDestinations(dependencies: AppDependencies) -> some View {
        modifier(CoachDestinations(dependencies: dependencies))
    }
}

/// The library or the camera, pushed over the page of ten places. It takes itself off the stack only while the
/// path is still the one it stood on top of: a path that moved on is left as it is.
private struct CoachPhotoSourcePage: View {
    let step: CoachPhotoStep
    let model: CoachPhotosModel
    let navigation: AppNavigation
    @State private var standing: NavigationPath?

    var body: some View {
        Group {
            switch step {
            case .library:
                PhotoLibraryPage(limit: max(model.placesLeft, 1),
                                 onPick: { pictures, unread in
                                     leave()
                                     if unread > 0 { model.reportFailedPick() }
                                     Task { await model.add(pictures) }
                                 },
                                 onFailure: {
                                     leave()
                                     model.reportFailedPick()
                                 })
            case .camera:
                CameraPage { shot in
                    leave()
                    Task { await model.add([shot]) }
                }
            }
        }
        .onAppear { standing = standing ?? navigation.coachesPath }
    }

    private func leave() {
        if let standing { navigation.popCoaches(from: standing) }
    }
}
