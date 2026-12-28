import SwiftUI

/// A coach's own page to pass on: whose page it is, the link as a QR code to scan off the screen or a printed
/// sheet, the link in full, the system's share and Copy, which says "Copied" in place for a moment. Nothing here
/// can fail and nothing is written, so the sheet mounts no popup and may be swiped away at any moment.
struct CoachShareSheet: View {
    let viewModel: CoachShareViewModel
    @Environment(\.dismiss) private var dismiss

    private typealias Copy = AppBranding.Coaches.Share

    var body: some View {
        NavigationStack {
            ContentScreen {
                ScrollView {
                    VStack(spacing: DesignTokens.Spacing.lg) {
                        DetailTitle(title: viewModel.name, caption: viewModel.headline.nonBlankTrimmed)
                        code
                        LinkShareCard(request: viewModel.shareRequest,
                                      labels: LinkShareLabels(share: Copy.action, copy: Copy.copy, copied: Copy.copied),
                                      identifiers: Self.linkIdentifiers,
                                      isCopied: viewModel.justCopied,
                                      onCopy: { await viewModel.copy() })
                    }
                    .frame(maxWidth: .infinity)
                    .padding(DesignTokens.Layout.detailMargin)
                    .readableColumn()
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .navigationTitle(Copy.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(AppBranding.done) { dismiss() }
                        .lilyToolbarTextButton()
                        .accessibilityIdentifier(AccessibilityIdentifiers.coachShareDone)
                }
            }
            .tint(Color.lilyAccent)
        }
        .lilyFormSheet()
    }

    /// The QR code on its light tile with what it is for under it; nothing where the device drew none.
    @ViewBuilder private var code: some View {
        if let image = viewModel.code {
            VStack(spacing: DesignTokens.Spacing.sm) {
                QRCodeView(image: image, label: Copy.codeLabel)
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachShareCode)
                Text(Copy.scanHint)
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private static let linkIdentifiers = LinkShareIdentifiers(link: AccessibilityIdentifiers.coachShareLink,
                                                              share: AccessibilityIdentifiers.coachShareSend,
                                                              copy: AccessibilityIdentifiers.coachShareCopy)
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: false)
    if let coach = coaches[MockCoachFixtures.martaID], let viewModel = dependencies.makeCoachShareViewModel(for: coach) {
        CoachShareSheet(viewModel: viewModel)
    }
}
#endif
