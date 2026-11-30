import SwiftUI

/// Every public group, pushed from the carousel's "See all": a search field that is always shown, a type dropdown
/// in the toolbar, and the paged cards. It opens on what the carousel shows, so the push lands on content. Works for
/// guests; a card opens the group's detail.
struct DiscoverGroupsView: View {
    @State private var viewModel: DiscoverGroupsViewModel

    init(dependencies: AppDependencies) {
        let viewModel = dependencies.makeDiscoverGroupsViewModel()
        viewModel.start(from: dependencies.lists.discover)
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        ContentScreen {
            DiscoverGroupList(viewModel: viewModel)
        }
        .navigationTitle(AppBranding.Groups.discoverTitle)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $viewModel.query,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: AppBranding.Groups.discover)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                TypeFilterButton(typeFilter: $viewModel.typeFilter, identifier: AccessibilityIdentifiers.groupsTypeFilter)
            }
        }
        .task { await viewModel.loadIfStaleNearTheUser() }
        .onDisappear { viewModel.cancel() }
    }
}

#Preview {
    NavigationStack {
        DiscoverGroupsView(dependencies: .makeMock())
    }
}
