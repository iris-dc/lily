import SwiftUI

/// The Premium offer, full screen: what Premium adds where the offer explains it, the plans, and after a
/// purchase the welcome. The root draws it over
/// the shell for an account that just registered; everywhere else the shell presents it as its one cover. It holds
/// its own stack, for the terms and the privacy policy, and closes through `onClose`; `onSeeProfile` closes it and
/// leads to the profile. Whoever mounts it mounts the error popup above it.
struct PaywallScreen: View {
    @State private var viewModel: PaywallViewModel
    @State private var legal: LegalDocument?
    private let language: AppLanguage
    private let onClose: () -> Void
    private let onSeeProfile: () -> Void
    @Environment(\.motion) private var motion

    private typealias Copy = AppBranding.Premium

    init(viewModel: PaywallViewModel,
         language: AppLanguage,
         onClose: @escaping () -> Void,
         onSeeProfile: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.language = language
        self.onClose = onClose
        self.onSeeProfile = onSeeProfile
    }

    var body: some View {
        NavigationStack {
            ContentScreen {
                page
                    .readableColumn()
                    .animation(motion.allowsMovement ? .smooth(duration: DesignTokens.Duration.normal) : nil,
                               value: viewModel.page)
            }
            // `.contain` first, or the identifier stamps every child and overrides theirs.
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.premiumOffer)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { closeItem }
            .navigationDestination(item: $legal) { document in
                LegalDocumentScreen(document: document, language: language)
            }
        }
        .task { await viewModel.load() }
        .onChange(of: viewModel.isMember) {
            if !viewModel.memberArrived() { onClose() }
        }
        .onDisappear { viewModel.noteClosed() }
    }

    @ViewBuilder private var page: some View {
        switch viewModel.page {
        case .advantages:
            PaywallAdvantagesView(viewModel: viewModel)
                .transition(.opacity)
        case .plans:
            PaywallPlansView(viewModel: viewModel, onClose: onClose) { legal = $0 }
                .transition(.opacity)
        case .welcome:
            PaywallWelcomeView(memberNumber: viewModel.memberNumber, onSeeProfile: onSeeProfile, onDone: onClose)
                .transition(.opacity)
        }
    }

    /// The way out, on every page but the welcome, whose two buttons are the ways on.
    @ToolbarContentBuilder private var closeItem: some ToolbarContent {
        if viewModel.page != .welcome {
            ToolbarItem(placement: .topBarTrailing) {
                Button(Copy.close, systemImage: DesignTokens.Symbols.dismiss, action: onClose)
                    .accessibilityIdentifier(AccessibilityIdentifiers.premiumClose)
            }
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    PaywallScreen(viewModel: dependencies.makePaywallViewModel(for: .profile),
                  language: .english,
                  onClose: {},
                  onSeeProfile: {})
}
#endif
