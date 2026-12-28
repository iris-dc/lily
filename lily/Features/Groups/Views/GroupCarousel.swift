import SwiftUI

/// The public groups above the Explore list: a "Groups" heading with "See all" and two rows of tiles, through
/// `TileCarousel`, shown while there is at least one group to show: what Discover answered, as the screen's filter
/// leaves it.
struct GroupCarousel: View {
    /// Tells each tile its distance.
    let viewModel: DiscoverGroupsViewModel
    let groups: [SportGroup]

    var body: some View {
        TileCarousel(items: groups,
                     title: AppBranding.Groups.title,
                     seeAll: DiscoverGroupsDestination(),
                     seeAllIdentifier: AccessibilityIdentifiers.groupsSeeAll,
                     identifier: AccessibilityIdentifiers.groupCarousel,
                     // A single group, as a filter may leave, takes one row and no empty second one.
                     rows: min(DesignTokens.Layout.groupCarouselRows, max(groups.count, 1)),
                     tileHeight: DesignTokens.Layout.groupTileHeight) { group, fillsWidth in
            GroupTileGrid.tile(for: group, distance: viewModel.distanceText(for: group), fillsWidth: fillsWidth)
        }
    }
}

/// Group tiles in a wrapping grid, for a regular width: the carousel's stand-in on Explore and the rows' on Home. Each
/// tile pushes the group on the stack it is in; every stack registers the group destinations.
struct GroupTileGrid: View {
    let groups: [SportGroup]
    let distance: (SportGroup) -> String?

    var body: some View {
        TileGrid(data: groups) { group in
            Self.tile(for: group, distance: distance(group), fillsWidth: true)
        }
    }

    static func tile(for group: SportGroup, distance: String?, fillsWidth: Bool) -> some View {
        TileLink(value: group, identifier: AccessibilityIdentifiers.groupRow(group.id)) {
            GroupTile(group: group, distance: distance, fillsWidth: fillsWidth)
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    let discover = dependencies.makeDiscoverGroupsViewModel()
    NavigationStack {
        ContentScreen {
            GroupCarousel(viewModel: discover, groups: discover.groups)
        }
    }
    .task {
        await discover.loadUserLocation()
        await discover.loadIfStale()
    }
}
#endif
