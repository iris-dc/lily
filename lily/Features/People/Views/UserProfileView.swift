import SwiftUI

/// Another person: their mark and name, "Message" for anyone but the caller, what they wrote about themselves, and what
/// the two share: groups, games and tournaments. The mark, the name and the button draw from what the opener knew;
/// the rest fades in under them when the profile answers. The view model decides what the caller may do; this
/// draws it.
struct UserProfileView: View {
    @State private var viewModel: UserProfileViewModel
    /// The sheet behind the member's chip, and whether its button was what closed it.
    @State private var showsMemberMark = false
    @State private var wantsOffer = false
    /// The profile photo the report sheet is up for.
    @State private var reporting: ReportTarget?
    @Environment(\.memberMarkOpensOffer) private var memberMarkOpensOffer
    @Environment(\.motion) private var motion
    let dependencies: AppDependencies

    private typealias Copy = AppBranding.People

    init(viewModel: UserProfileViewModel, dependencies: AppDependencies) {
        _viewModel = State(initialValue: viewModel)
        self.dependencies = dependencies
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        return ContentScreen {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                    header
                    // The header stays out of the fade, so the answer changes nothing above what it brings.
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                        content
                    }
                    .arrivalFade(on: viewModel.phase)
                }
                .padding(.vertical, DesignTokens.Spacing.xl)
                .readableColumn()
            }
        }
        .navigationTitle(viewModel.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
        .pinnedBottomBar {
            if viewModel.canMessage {
                DetailActionBar {
                    EmptyView()
                } primary: {
                    messageButton
                }
            }
        }
        .toolbar { menuItem }
        .chatDestination(item: $viewModel.openedConversation, dependencies: dependencies)
        // The profile is read again once the sheet goes: a photo found gone must not stay on offer.
        .sheet(item: $reporting, onDismiss: { Task { await viewModel.load() } }, content: { target in
            ReportSheet(viewModel: dependencies.makeReportViewModel(for: target, title: AppBranding.Photos.report),
                        errorCenter: dependencies.errorCenter)
        })
        .sheet(isPresented: $showsMemberMark, onDismiss: memberMarkDismissed) {
            MemberMarkSheet(name: viewModel.displayName) {
                wantsOffer = true
                showsMemberMark = false
            }
        }
        .task { await viewModel.load() }
    }

    /// The bar's menu, there only while it has something to offer: reporting the photo of someone who shows one.
    @ToolbarContentBuilder private var menuItem: some ToolbarContent {
        if viewModel.canReportPhoto {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button(AppBranding.Photos.report, systemImage: DesignTokens.Symbols.report) {
                        reporting = viewModel.photoReportTarget
                    }
                    .accessibilityIdentifier(AccessibilityIdentifiers.profileReportPhoto)
                } label: {
                    Label(AppBranding.Photos.more, systemImage: DesignTokens.Symbols.more)
                }
                .accessibilityIdentifier(AccessibilityIdentifiers.profileMore)
            }
        }
    }

    /// The mark, the name and, for a subscriber, the ring and the chip, which fade in with the answer.
    private var header: some View {
        HStack(spacing: DesignTokens.Spacing.lg) {
            AvatarCircle(initials: viewModel.displayName.initials, photo: viewModel.avatar)
                .premiumRing(isMember)
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                ScreenTitle(text: viewModel.displayName)
                if isMember {
                    memberChip
                        .transition(.opacity)
                }
            }
        }
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
        // The ring and the chip move the header: not the user's own drag, so the motion preference decides.
        .animation(motion.allowsMovement ? .easeInOut(duration: DesignTokens.Duration.fast) : nil, value: isMember)
    }

    /// Whether this person wears the subscriber's mark, in a build with Premium: the caller by what the
    /// store knows of them, which a purchase turns at once, anyone else by their profile.
    private var isMember: Bool {
        guard AppConfig.FeatureFlags.premium else { return false }
        if viewModel.isSelf { return dependencies.premium.store.isPremium }
        guard case .loaded(let profile) = viewModel.state else { return false }
        return profile.premium
    }

    /// The chip is the way to the offer for whom `MemberMarkDoor` opens it, and only a mark for anyone else. The
    /// button takes taps a little beyond the chip, which is lower than a finger, without taking more room in the
    /// header.
    @ViewBuilder private var memberChip: some View {
        let room = DesignTokens.Layout.premiumChipTapRoom
        if MemberMarkDoor.isOpen(isSelf: viewModel.isSelf,
                                 isSignedIn: dependencies.sessionController.state.user != nil,
                                 viewer: dependencies.premium.store.state) {
            Button(action: openMemberMark) {
                PremiumChip()
                    .padding(.vertical, room)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .padding(.vertical, -room)
        } else {
            PremiumChip()
        }
    }

    /// The small sheet first; where this page already stands in a sheet, the offer itself.
    private func openMemberMark() {
        dependencies.logger.info(.premium, "Member's mark tapped on profile \(viewModel.userID)")
        if memberMarkOpensOffer {
            Task { await dependencies.navigation.offerPremium(.memberMark) }
        } else {
            showsMemberMark = true
        }
    }

    /// The sheet has gone: its button leads on to the offer, a swipe leads nowhere.
    private func memberMarkDismissed() {
        guard wantsOffer else { return }
        wantsOffer = false
        Task { await dependencies.navigation.offerPremium(.memberMark) }
    }

    /// Opens (or reopens) the direct conversation from the pinned bar, like a detail's primary action; it keeps its
    /// look in flight, only the second tap is guarded.
    private var messageButton: some View {
        AsyncButton(action: { await viewModel.message() },
                    label: { Label(Copy.message, systemImage: DesignTokens.Symbols.chat) })
        .lilyProminentButton()
        .accessibilityIdentifier(AccessibilityIdentifiers.profileMessage)
    }

    /// The bio and what the two share, once the profile answered: one wait, or one retry, for all of it.
    @ViewBuilder private var content: some View {
        switch viewModel.state {
        case .loading:
            LoadingSpace()
                .frame(maxWidth: .infinity)
                .padding(.vertical, DesignTokens.Spacing.lg)
        case .failed:
            loadFailed
        case .loaded(let profile):
            loaded(profile)
        }
    }

    @ViewBuilder private func loaded(_ profile: UserProfile) -> some View {
        if let bio = profile.bio {
            Text(bio)
                .font(.body)
                .padding(.horizontal, DesignTokens.Layout.screenMargin)
                .accessibilityIdentifier(AccessibilityIdentifiers.profileBio)
        }
        RowsSection(title: Copy.sharedGroupsTitle, emptyNote: Copy.noSharedGroups, items: profile.sharedGroups) {
            SharedGroupRow(group: $0)
        }
        RowsSection(title: Copy.sharedEventsTitle, emptyNote: Copy.noSharedEvents, items: profile.sharedEvents) {
            SharedEventRow(event: $0)
        }
        RowsSection(title: Copy.sharedTournamentsTitle,
                    emptyNote: Copy.noSharedTournaments,
                    items: profile.sharedTournaments) {
            SharedTournamentRow(tournament: $0)
        }
    }

    /// The popup said what went wrong; the screen offers the retry.
    private var loadFailed: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            SectionNote(text: Copy.loadFailedTitle)
            Button(AppBranding.Groups.tryAgain) { Task { await viewModel.load() } }
                .lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)
                .padding(.horizontal, DesignTokens.Layout.screenMargin)
        }
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    let marta = UserProfileDestination(userId: MockGroupFixtures.memberID(for: "Marta"), displayName: "Marta")
    NavigationStack {
        UserProfileView(viewModel: dependencies.makeUserProfileViewModel(for: marta), dependencies: dependencies)
    }
}
