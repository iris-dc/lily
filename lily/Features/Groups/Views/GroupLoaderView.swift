import SwiftUI

/// A group reached through a reference (an event's "Hosted in" badge), through `LoaderScreen`: the reference's name
/// titles the screen at once and the detail fades in when the fetch answers; gone groups get the "no longer
/// available" state, other failures a retry.
struct GroupLoaderView: View {
    @State private var viewModel: GroupLoaderViewModel
    private let dependencies: AppDependencies

    private typealias Copy = AppBranding.Groups

    init(viewModel: GroupLoaderViewModel, dependencies: AppDependencies) {
        _viewModel = State(initialValue: viewModel)
        self.dependencies = dependencies
    }

    var body: some View {
        LoaderScreen(title: viewModel.ref.name, phase: viewModel.phase, gone: gone, failed: failed) {
            if let group = viewModel.group {
                GroupDetailView(viewModel: dependencies.makeGroupDetailViewModel(for: group, context: .standalone),
                                dependencies: dependencies)
            }
        }
        .task { await viewModel.loadIfNeeded() }
    }

    private var gone: EmptyStateView {
        EmptyStateView(symbolName: DesignTokens.Symbols.groups,
                       title: Copy.unavailable,
                       message: Copy.unavailableMessage)
    }

    private var failed: EmptyStateView {
        .loadFailed(title: Copy.loadFailedTitle,
                    message: Copy.loadFailedMessage,
                    actionTitle: Copy.tryAgain) {
            Task { await viewModel.load() }
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        GroupLoaderView(viewModel: dependencies.makeGroupLoaderViewModel(ref: MockGroupFixtures.make(now: .now)[0].ref),
                        dependencies: dependencies)
    }
}
#endif
