import SwiftUI

/// An event reached by id and name alone (an event room's info button), through `LoaderScreen`: the name titles the
/// screen at once and the detail fades in when the fetch answers; gone events get the "no longer available" state,
/// other failures a retry.
struct EventLoaderView: View {
    @State private var viewModel: EventLoaderViewModel
    private let dependencies: AppDependencies

    private typealias Copy = AppBranding.Events

    init(viewModel: EventLoaderViewModel, dependencies: AppDependencies) {
        _viewModel = State(initialValue: viewModel)
        self.dependencies = dependencies
    }

    var body: some View {
        LoaderScreen(title: viewModel.destination.name, phase: viewModel.phase, gone: gone, failed: failed) {
            if let event = viewModel.event {
                // The lists behind reload on the change tracker, like the Chats stack's own `SportEvent` destination.
                EventDetailView(viewModel: dependencies.makeEventDetailViewModel(
                    for: event, context: viewModel.destination.context) { _ in
                    dependencies.eventChanges.recordChange()
                }, dependencies: dependencies)
            }
        }
        .task { await viewModel.loadIfNeeded() }
    }

    private var gone: EmptyStateView {
        EmptyStateView(symbolName: DesignTokens.Symbols.game,
                       title: Copy.unavailable,
                       message: AppBranding.Groups.unavailableMessage)
    }

    private var failed: EmptyStateView {
        .loadFailed(title: Copy.detailLoadFailedTitle,
                    message: AppBranding.Groups.loadFailedMessage,
                    actionTitle: AppBranding.Groups.tryAgain) {
            Task { await viewModel.load() }
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    let destination = EventDestination(id: "mock-event-0", name: "Sunset 5-a-side")
    NavigationStack {
        EventLoaderView(viewModel: dependencies.makeEventLoaderViewModel(for: destination), dependencies: dependencies)
    }
}
#endif
