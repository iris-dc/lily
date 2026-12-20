import SwiftUI

/// The signed-in settings, pushed from the profile root's link row: the language and currency cards, the contact
/// form, the privacy policy, the terms of use and the delete-account flow (each pushed in place, never a sheet over
/// the profile sheet), Sign out and Delete account at the end. Guests never reach it: their three rows stay inline on the profile root. Like `ProfileView`, the screen
/// re-renders in place when the language changes (`language` is an input for that alone), so a pick made here never
/// pops the push.
struct SettingsScreen: View {
    let dependencies: AppDependencies
    /// The language the copy is in; a change re-runs this body and, through it, every row's.
    let language: AppLanguage
    @State private var isFeedbackPresented = false
    @State private var isNotificationsPresented = false
    @State private var isDeletePresented = false
    @State private var isPrivacyPresented = false
    @State private var isTermsPresented = false
    @Environment(\.layoutMode) private var layoutMode

    var body: some View {
        ContentScreen {
            // Scrolls only once the rows outgrow the screen (an accessibility size); at the default size it sits still.
            ScrollView {
                VStack(spacing: DesignTokens.Spacing.xl) {
                    LanguageRow(language: dependencies.language)
                    CurrencyRow(currency: dependencies.currency)
                    // Its only input is a closure, which SwiftUI does not count as a change, so it would keep the old copy.
                    notificationsRow
                    FeedbackRow { isFeedbackPresented = true }
                        .id(language)
                    privacyRow
                    termsRow
                    accountActions
                }
                .padding(.horizontal, DesignTokens.Layout.screenMargin)
                .padding(.vertical, DesignTokens.Spacing.xl)
                .readableColumn()
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .navigationTitle(AppBranding.Settings.title)
        .navigationDestination(isPresented: $isNotificationsPresented) {
            NotificationsScreen(viewModel: dependencies.makeNotificationsViewModel())
        }
        .navigationDestination(isPresented: $isPrivacyPresented) {
            PrivacyPolicyScreen(language: language)
        }
        .navigationDestination(isPresented: $isTermsPresented) {
            TermsScreen(language: language)
        }
        // A flag's destination is built on every pass of this body, not only when shown: these factories must stay
        // free of side effects (the page keeps its own model in `@State`).
        .navigationDestination(isPresented: $isFeedbackPresented) {
            FeedbackScreen(viewModel: dependencies.makeFeedbackViewModel())
        }
        .navigationDestination(isPresented: $isDeletePresented) {
            DeleteAccountScreen(viewModel: dependencies.makeDeleteAccountViewModel(),
                                onManageSubscription: dependencies.premiumDeletionNote)
        }
    }

    /// Which reminders reach this device: the permission's state and the per-kind switches, read in place.
    private var notificationsRow: some View {
        SettingsLinkRow(title: AppBranding.Notifications.title,
                        subtitle: AppBranding.Notifications.rowSubtitle,
                        systemImage: DesignTokens.Symbols.notifications,
                        identifier: AccessibilityIdentifiers.settingsNotifications) { isNotificationsPresented = true }
    }

    /// The policy itself, read in place: no browser round trip for reading it.
    private var privacyRow: some View {
        SettingsLinkRow(title: AppBranding.Moderation.privacyLink,
                        subtitle: AppBranding.Settings.privacySubtitle,
                        systemImage: DesignTokens.Symbols.privacy,
                        identifier: AccessibilityIdentifiers.settingsPrivacy) { isPrivacyPresented = true }
    }

    /// The terms read in place too: agreement is by use, so they are reading content
    /// like the policy above, with no version stamp and nothing to accept.
    private var termsRow: some View {
        SettingsLinkRow(title: AppBranding.Moderation.termsLink,
                        subtitle: AppBranding.Settings.termsSubtitle,
                        systemImage: DesignTokens.Symbols.terms,
                        identifier: AccessibilityIdentifiers.settingsTerms) { isTermsPresented = true }
    }

    /// Sign out and Delete account read as one account-actions group: flush, since each label already carries the
    /// 44 pt hit area, whose slack keeps the labels apart; the list's own spacing above marks the break from the rows.
    /// On a regular layout the iPad's fixed-height form sheet folds right across the red label, cutting it mid-glyph;
    /// the clearance drops the group below the fold, so the fold lands on blank slack and a scroll reveals the pair.
    private var accountActions: some View {
        VStack(spacing: DesignTokens.Spacing.accountActions) {
            signOutButton
            deleteAccountButton
        }
        .padding(.top, layoutMode.isRegular ? DesignTokens.Spacing.accountActionsFoldClearance : 0)
    }

    /// A full-width text action at the list's end, off the profile header.
    private var signOutButton: some View {
        Button {
            Task { await signOut() }
        } label: {
            Text(AppBranding.signOutAction)
                .frame(maxWidth: .infinity)
        }
        .lilyTextButton()
        .accessibilityIdentifier(AccessibilityIdentifiers.settingsSignOut)
    }

    /// The sheet goes down and the landing fades in while the session says its last word, so the way back to the
    /// landing is seen and the session ends out of sight. Only the sign-out that covered the shell uncovers it: a
    /// second tap is turned away at once, and must leave the first one's cover alone.
    private func signOut() async {
        var left = false
        await dependencies.sessionController.signOut {
            left = true
            await dependencies.navigation.leaveShell()
        }
        if left { dependencies.navigation.shellLeaveDidSettle() }
    }

    /// The destructive end of the list (the relocation contract): the flow itself is `DeleteAccountScreen`; red, so it
    /// never reads as another preference.
    private var deleteAccountButton: some View {
        Button(role: .destructive) {
            isDeletePresented = true
        } label: {
            Text(AppBranding.DeleteAccount.title)
                .frame(maxWidth: .infinity)
        }
        .lilyTextButton(color: .red)
        .accessibilityIdentifier(AccessibilityIdentifiers.settingsDeleteAccount)
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        SettingsScreen(dependencies: dependencies, language: dependencies.language.language)
    }
}
