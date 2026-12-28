import SwiftUI

/// Every public group, pushed from the carousel's "See all": a search field that is always shown, a type dropdown
/// in the toolbar, and the paged cards. It opens on what the carousel shows, so the push lands on content. Works for
/// guests; a card opens the group's detail.
struct DiscoverGroupsView: View {
    @State private var viewModel: DiscoverGroupsViewModel
    /// The screen's bottom safe area: the type panel ends above it.
    @State private var footInset: CGFloat = 0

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
        .onGeometryChange(for: CGFloat.self, of: \.safeAreaInsets.bottom) { footInset = $0 }
        .navigationTitle(AppBranding.Groups.discoverTitle)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $viewModel.query,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: AppBranding.Groups.discover)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                TypeFilterButton(typeFilter: $viewModel.typeFilter,
                                 identifier: AccessibilityIdentifiers.groupsTypeFilter,
                                 footInset: footInset)
            }
        }
        .task { await viewModel.loadIfStaleNearTheUser() }
        .onDisappear { viewModel.cancel() }
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        DiscoverGroupsView(dependencies: .makeMock())
    }
}
#endif
