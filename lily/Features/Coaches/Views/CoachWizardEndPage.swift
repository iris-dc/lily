import SwiftUI
import UIKit

/// The flow's end, once the coach is stored: it says it worked and offers what a new coach does next. A row hands
/// the new page's link to the system's share; one leads to the schedule, where single days are blocked; another
/// asks for the notification permission while it is not granted, and goes once it is; the button opens the
/// Coaching pane, which stands under the flow already.
/// Nothing leads back: the page has no Back and no Cancel, and nothing typed is left to lose, so the sheet may be
/// swiped away, onto that pane as well. Drawn over the shell's one aurora, like every page of the flow.
struct CoachWizardEndPage: View {
    let wizard: CoachWizardModel
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.motion) private var motion

    private typealias Copy = AppBranding.Coaches.Become

    var body: some View {
        ScrollView {
            VStack(spacing: DesignTokens.Spacing.xl) {
                header
                rows
            }
            .padding(DesignTokens.Layout.screenMargin)
            .padding(.bottom, DesignTokens.Layout.wizardBarClearance)
            .readableColumn()
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) { openButton }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachWizardDone)
        .containerBackground(Color.clear, for: .navigation)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .task { await wizard.notifications?.refresh() }
        // Back from the system settings: the permission may have been granted there.
        .onChange(of: scenePhase) {
            guard scenePhase == .active else { return }
            Task { await wizard.notifications?.refresh() }
        }
    }

    /// The coaches mark in the accent over the centred title and its line.
    private var header: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            Image(systemName: DesignTokens.Symbols.coaches)
                .font(.system(size: DesignTokens.Layout.coachDoneGlyph))
                .foregroundStyle(Color.lilyAccent)
                .accessibilityHidden(true)
            DetailTitle(title: Copy.doneTitle, caption: Copy.doneMessage)
        }
        .frame(maxWidth: .infinity)
    }

    private var rows: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            sharePageRow
            GlassNavigationRow(title: Copy.blockDaysTitle,
                               subtitle: Copy.blockDaysSubtitle,
                               systemImage: DesignTokens.Symbols.game,
                               identifier: AccessibilityIdentifiers.coachDoneBlockDays) { wizard.finish(.schedule) }
            if wizard.offersNotifications {
                GlassNavigationRow(title: Copy.notificationsTitle,
                                   subtitle: Copy.notificationsSubtitle,
                                   systemImage: DesignTokens.Symbols.notifications,
                                   identifier: AccessibilityIdentifiers.coachDoneNotifications,
                                   action: turnNotificationsOn)
            }
        }
        // One column for the marks, so the titles start on one line whatever a mark's width.
        .labelStyle(.iconColumn)
        // The permission's answer arrives after the page: its row fades in, and out once it is granted.
        .animation(motion.allowsMovement ? .arrival : nil, value: wizard.offersNotifications)
    }

    /// "Share your coach page", first among the rows and drawn as they are: the system's share of the new
    /// coach's link and nothing more, since the flow is itself a sheet and a sheet presents no other. The QR
    /// code is on the Coaching pane's chip and on the coach's own page.
    @ViewBuilder private var sharePageRow: some View {
        if let link = wizard.shareLink, let coachID = wizard.storedCoach?.id {
            ShareButton(request: .coachPage(link, coachID: coachID)) {
                GlassCard {
                    HStack(spacing: DesignTokens.Spacing.md) {
                        GlassNavigationRowLabel(title: AppBranding.Coaches.Share.title,
                                                subtitle: AppBranding.Coaches.Share.subtitle,
                                                systemImage: DesignTokens.Symbols.share)
                        Spacer()
                        Image(systemName: DesignTokens.Symbols.chevron)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .buttonStyle(.plain)
            .lilyHoverable()
            .accessibilityIdentifier(AccessibilityIdentifiers.coachDoneShare)
        }
    }

    /// The bar's one button, at the metrics every step's bar keeps.
    private var openButton: some View {
        Button(Copy.openCoaching) { wizard.finish(.coaching) }
            .lilyProminentButton()
            .accessibilityIdentifier(AccessibilityIdentifiers.coachDoneOpen)
            .padding(.horizontal, DesignTokens.Layout.screenMargin)
            .padding(.vertical, DesignTokens.Spacing.md)
            .frame(maxWidth: .infinity)
    }

    /// The system's prompt while it was never answered (a grant registers the device, and the row goes); once
    /// it was declined only the system settings turn the permission on.
    private func turnNotificationsOn() {
        guard wizard.notificationsNeedSystemSettings else {
            Task { await wizard.notifications?.enable() }
            return
        }
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    ContentScreen {
        NavigationStack {
            CoachWizardEndPage(wizard: dependencies.makeCoachWizardModel())
        }
    }
}
#endif
