import SwiftUI

/// A coach's page: who they are (the initials, the name, the headline, the sports), three numbers, what they wrote
/// about themselves, the prices with each offer's packs, the place with its map, and the reviews. The pinned bar
/// holds the chat circle and "Book a session", and a pack's row raises "Get a pack" on the tab's sheet
/// (`PackRequestSheetHost`), which goes down again if the coach, read anew, no longer offers that pack; a guest
/// tapping any of them is asked to sign in. The view model decides what is offered; this draws it. The chat is
/// pushed on this stack, so Back returns here. The page opens on whatever is known of the coach: all of it from a
/// copy, the header alone from what the opener knew, and what is read later fades in under it.
struct CoachPageView: View {
    @State private var viewModel: CoachPageViewModel
    @State private var isSigningIn = false
    /// The review or the photo the report sheet is up for.
    @State private var reporting: ReportTarget?
    /// The share sheet's model while the caller's own page has it up.
    @State private var sharing: CoachShareViewModel?
    /// Where the bar's share stands, for the system's sheet to point at.
    @State private var shareAnchor = ShareAnchor()
    /// The photo of the coach's that is open full screen.
    @State private var viewing: ViewedCoachPhoto?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.motion) private var motion
    private let dependencies: AppDependencies

    init(viewModel: CoachPageViewModel, dependencies: AppDependencies) {
        _viewModel = State(initialValue: viewModel)
        self.dependencies = dependencies
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        return ContentScreen {
            content
                .arrivalFade(on: screenPhase)
        }
        .barShareAnchor(shareAnchor)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
        .pinnedBottomBar { CoachPageBar(viewModel: viewModel, onGuestAsk: askToSignIn(for:)) }
        .toolbar { shareItem }
        // Every appearance and every change to anything of coaches reads the page again.
        .task(id: dependencies.coachChanges.version) { await viewModel.load() }
        // Roughly where a coach without a venue works, asked of this device once a coach is on screen.
        .task(id: viewModel.areaSpot) { await viewModel.nameArea() }
        // Deleted or suspended: there is nothing left to show here.
        .onChange(of: viewModel.isGone) {
            guard viewModel.isGone else { return }
            dependencies.packSheet.takeDown(goneCoach: viewModel.coachID)
            dismiss()
        }
        .sheet(isPresented: $isSigningIn) {
            SignInSheet(session: dependencies.sessionController,
                        errorCenter: dependencies.errorCenter,
                        language: dependencies.language.language)
        }
        // The page is read again once the sheet goes: a photo or a review found gone must not stay on offer.
        .sheet(item: $reporting, onDismiss: { Task { await viewModel.load() } }, content: { target in
            ReportSheet(viewModel: dependencies.makeReportViewModel(for: target, title: reportTitle(for: target)),
                        errorCenter: dependencies.errorCenter)
        })
        .sheet(item: $sharing) { CoachShareSheet(viewModel: $0) }
        .coachPhotoViewer(of: viewModel.coach, viewing: $viewing, canReport: viewModel.canReportPhotos) { reporting = $0 }
        .onChange(of: viewModel.coach) { _, fresh in dependencies.packSheet.takeDown(outdatedBy: fresh) }
    }

    /// The bar's share: one item and one button whoever the page is of, off while the coach is awaited, so the
    /// item a finger finds is the one that stood there before the page settled. A page that will have nobody to
    /// pass on holds none.
    @ToolbarContentBuilder private var shareItem: some ToolbarContent {
        if viewModel.share.isOffered {
            ToolbarItem(placement: .topBarTrailing) {
                Button(AppBranding.Coaches.Share.action, systemImage: DesignTokens.Symbols.share, action: share)
                    // Over a cover the glyph is ink, like the bar's back: the accent does not read on a photo.
                    .tint(viewModel.coach?.photos.isEmpty == false ? Color.lilyInk : nil)
                    .disabled(!viewModel.share.isReady)
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachPageShare)
            }
        }
    }

    /// The page's link to pass on, as the view model says for this page (`CoachPageShare`). Anyone's page hands
    /// it to the system's share, which the app's presenter puts up; the caller's own raises the sheet with the
    /// QR code, which this page may present: it stands on a tab's stack, never in a sheet.
    private func share() {
        switch viewModel.share {
        case .awaited, .none:
            break
        case .link(let request):
            dependencies.sharePresenter.share(request, from: shareAnchor)
        case .sheet:
            sharing = viewModel.coach.flatMap { dependencies.makeCoachShareViewModel(for: $0) }
        }
    }

    /// The top of the page as far as it is known: the coach's, else what the opener knew of them.
    private var hero: CoachHero? {
        if let coach = viewModel.coach {
            let target = viewModel.avatarReportTarget
            return CoachHero(coach: coach).reportingPhoto(target.map { target in { reporting = target } })
        }
        return viewModel.intro.map { CoachHero(intro: $0) }
    }

    /// What the whole screen fades on. A page that opened on its header stays while the rest arrives under it;
    /// one opened on an id alone waits whole and arrives whole.
    private var screenPhase: ListState { hero == nil ? viewModel.state : .content }

    /// The header with the coach's sections under it; with nothing to draw a header from, the space the page is
    /// awaited in, or the retry after a failed read.
    @ViewBuilder private var content: some View {
        if let hero {
            GeometryReader { proxy in
                page(hero, topInset: proxy.safeAreaInsets.top, width: proxy.size.width)
            }
        } else if viewModel.loadFailed {
            retry
                .readableColumn()
        } else {
            LoadingSpace()
        }
    }

    /// The header with the coach's sections under it, and behind their top the cover of a coach who has photos.
    private func page(_ hero: CoachHero, topInset: CGFloat, width: CGFloat) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                // The coach's own lines fade into a header drawn from the opener's, which is joined, not
                // swapped. On the sections' clock, so a header that grows moves with what fades in under it;
                // where nothing may move it stands grown at once.
                hero
                    .animation(motion.allowsMovement ? .arrival : nil, value: viewModel.state)
                sections
                    .arrivalFade(on: viewModel.state)
            }
            .padding(DesignTokens.Layout.detailMargin)
            .readableColumn()
            .background(alignment: .top) {
                if let cover = viewModel.coach?.photos.first {
                    CoachCover(photo: cover, total: viewModel.coach?.photos.count ?? 1, topInset: topInset, width: width) {
                        viewing = ViewedCoachPhoto(place: 0)
                    }
                }
            }
        }
        .coverBarTitle(viewModel.title, hasCover: viewModel.coach?.photos.isEmpty == false)
    }

    /// Everything under the header: the coach's sections once read; before that the space they are awaited in, or
    /// the retry after a failed read.
    @ViewBuilder private var sections: some View {
        if let coach = viewModel.coach {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                CoachStatsRow(coach: coach)
                CoachPhotoStrip(photos: coach.photos) { viewing = ViewedCoachPhoto(place: $0) }
                if !coach.about.isEmpty {
                    DetailSection(title: AppBranding.People.aboutSection) {
                        GlassCard { Text(coach.about).font(.body) }
                    }
                }
                CoachPricesSection(offers: coach.offers, packs: viewModel.packs) { offer, pack in
                    askForPack(pack, of: offer, from: coach)
                }
                CoachPlaceSection(coach: coach, area: viewModel.areaLine, distance: distance(to: coach))
                CoachReviewsSection(rating: coach.rating,
                                    reviews: viewModel.shownReviews,
                                    hasLoaded: viewModel.hasLoadedReviews,
                                    onRetry: retryReviews,
                                    seeAll: viewModel.reviewsDestination,
                                    onWrite: writeReview,
                                    reportAction: reportAction(for:))
            }
        } else if viewModel.loadFailed {
            retry
        } else {
            LoadingSpace()
                .frame(maxWidth: .infinity)
                .padding(.vertical, DesignTokens.Spacing.xxl)
        }
    }

    /// The popup said what went wrong; the screen offers the retry, so its line names that and not Find's pull.
    /// The retry gives way to the wait while its read is out.
    private var retry: some View {
        EmptyStateView.loadFailed(title: ErrorMessageMapper.message(for: .coachesUnavailable).title,
                                  message: AppBranding.Groups.loadFailedMessage,
                                  actionTitle: AppBranding.Groups.tryAgain) {
            Task { await viewModel.retry() }
        }
    }

    /// The reviews' read failed and nothing is out: the section's retry reads the page again.
    private var retryReviews: (() -> Void)? {
        guard viewModel.reviewsFailed else { return nil }
        return { Task { await viewModel.retry() } }
    }

    /// The review of the caller's finished session with this coach, on the shell's one review sheet; `nil` while
    /// there is no such session.
    private var writeReview: (() -> Void)? {
        guard let booking = viewModel.sessionToReview else { return nil }
        return { dependencies.reviewPrompt.open(booking) }
    }

    /// What the report sheet is titled: a photo's report, or a review's.
    private func reportTitle(for target: ReportTarget) -> String {
        switch target.kind {
        case .coachPhoto, .avatar: AppBranding.Photos.report
        case .review, .message, .group, .tournament: AppBranding.Coaches.Review.report
        }
    }

    private func reportAction(for review: CoachReview) -> (() -> Void)? {
        guard viewModel.canReport(review) else { return nil }
        return { reporting = .review(review) }
    }

    /// The distance from the position Find's list holds: the page asks for none of its own.
    private func distance(to coach: Coach) -> String? {
        dependencies.lists.coaches.distanceText(for: coach)
    }

    private func askToSignIn(for what: String) {
        dependencies.logger.info(.auth, "Guest asked to \(what) on a coach's page; showing sign-in")
        isSigningIn = true
    }

    /// A signed-in caller gets the sheet that asks for the pack; a guest signs in first.
    private func askForPack(_ pack: OfferPack, of offer: CoachOffer, from coach: Coach) {
        guard viewModel.packs == .open else {
            askToSignIn(for: "get a pack")
            return
        }
        dependencies.logger.info(.coaches, "Asking coach \(coach.id) for a pack of \(pack.sessions) of offer \(offer.id)")
        dependencies.packSheet.raise(dependencies.makePackRequestViewModel(coach: coach, offer: offer, pack: pack))
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        CoachPageView(viewModel: dependencies.makeCoachPageViewModel(for: CoachDestination(id: MockCoachFixtures.martaID)),
                      dependencies: dependencies)
    }
}
