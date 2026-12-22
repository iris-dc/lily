import SwiftUI

/// Photos opened full screen: one to a page, swiped through, over black, each pinched larger and carried about
/// (`PhotoViewerPage`). The bar holds the way out, which photo of how many is shown and, where the caller may, the
/// menu that reports the one shown. A cover over a screen that stands on a tab's stack, never over a sheet.
struct PhotoViewer: View {
    /// A photo and its shape, width over height: how it fits a page decides how far it can be carried there.
    struct Item: Hashable {
        let photo: RemotePhoto
        let aspect: CGFloat
    }

    let photos: [Item]
    /// The place the viewer opens at.
    private let start: Int
    /// The place the pages stand at; the scroll view writes it as they turn.
    @State private var shown: Int
    /// Reports the photo at this place; `nil` where there is nobody to report to (a guest) or nothing to report
    /// (the caller's own).
    private let onReport: ((Int) -> Void)?
    /// The places whose photo is magnified or being pinched: each page answers for itself, so one that settles
    /// after the pages moved on cannot leave another's held.
    @State private var zoomed: Set<Int> = []
    @Environment(\.dismiss) private var dismiss

    private typealias Copy = AppBranding.Photos

    init(photos: [Item], index: Int, onReport: ((Int) -> Void)? = nil) {
        self.photos = photos
        self.onReport = onReport
        start = index
        _shown = State(initialValue: index)
    }

    /// The photo on screen, held inside the photos there are: a coach read again under the viewer may hold fewer.
    private var index: Int { min(max(shown, 0), max(photos.count - 1, 0)) }

    /// What the scroll view reads and writes. A scroll that names no page (between two, or while it is laid out
    /// again) changes nothing: the pages are still where they last stood.
    private var shownPlace: Binding<Int?> {
        Binding(get: { shown }, set: { place in
            if let place { shown = place }
        })
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            pages
        }
        .safeAreaInset(edge: .top) { bar }
        .safeAreaInset(edge: .bottom) { dots }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.photoViewer)
        .preferredColorScheme(.dark)
    }

    /// The photos side by side, a page each. A scroll view and not a paged tab view: a tab view's pages turn
    /// under a swipe whatever is disabled on it, and a magnified photo is what a swipe must move. Each page is as
    /// wide as the viewer, which is a cover over the whole window, and cut to its own frame, so a magnified photo
    /// stays out of the bar and off its neighbours.
    private var pages: some View {
        ScrollViewReader { reader in
            scroller
                // The pages open at the photo that was tapped: a position given as a first value is not taken.
                .onAppear { reader.scrollTo(start, anchor: .leading) }
                // A scroll view stops where it stands when scrolling is switched off: a photo magnified while
                // the pages were still moving is brought onto its page.
                .onChange(of: zoomed.contains(index)) { _, isHeld in
                    if isHeld { reader.scrollTo(index, anchor: .leading) }
                }
        }
    }

    private var scroller: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(Array(photos.enumerated()), id: \.offset) { place, item in
                    GeometryReader { proxy in
                        PhotoViewerPage(photo: item.photo,
                                        aspect: item.aspect,
                                        size: proxy.size,
                                        label: Copy.photoNumber(place + 1, of: photos.count),
                                        isShown: place == index) { isZoomed in
                            if isZoomed { zoomed.insert(place) } else { zoomed.remove(place) }
                        }
                    }
                    .containerRelativeFrame(.horizontal)
                    .clipped()
                    .id(place)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: shownPlace)
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .scrollDisabled(zoomed.contains(index))
    }

    private var bar: some View {
        HStack {
            Button { dismiss() } label: { glyph(DesignTokens.Symbols.closeViewer) }
                .lilyGlassIconButton(controlSize: .regular)
                .accessibilityLabel(AppBranding.Forms.close)
                .accessibilityIdentifier(AccessibilityIdentifiers.photoViewerClose)
            Spacer()
            if let onReport {
                Menu {
                    Button(Copy.report, systemImage: DesignTokens.Symbols.report) { onReport(index) }
                        .accessibilityIdentifier(AccessibilityIdentifiers.photoViewerReport)
                } label: {
                    glyph(DesignTokens.Symbols.viewerMore)
                }
                .menuStyle(.button)
                .lilyGlassIconButton(controlSize: .regular)
                .accessibilityLabel(Copy.more)
                .accessibilityIdentifier(AccessibilityIdentifiers.photoViewerMenu)
            }
        }
        .overlay {
            // One photo is not counted.
            if photos.count > 1 {
                Text(Copy.count(index + 1, of: photos.count))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .accessibilityIdentifier(AccessibilityIdentifiers.photoViewerCount)
            }
        }
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
        .padding(.vertical, DesignTokens.Spacing.sm)
    }

    /// A bar glyph in a box of one size: a circle is drawn round its label, and the two glyphs are not one shape.
    private func glyph(_ name: String) -> some View {
        Image(systemName: name)
            .frame(width: DesignTokens.Layout.viewerGlyphBox, height: DesignTokens.Layout.viewerGlyphBox)
    }

    /// Which photo is shown, as dots; one photo needs none.
    @ViewBuilder private var dots: some View {
        if photos.count > 1 {
            HStack(spacing: DesignTokens.Spacing.sm) {
                ForEach(photos.indices, id: \.self) { place in
                    Circle()
                        .fill(Color.white.opacity(place == index ? 1 : DesignTokens.Opacity.viewerDotIdle))
                        .frame(width: DesignTokens.Layout.viewerDot, height: DesignTokens.Layout.viewerDot)
                }
            }
            .padding(.bottom, DesignTokens.Spacing.lg)
            .accessibilityHidden(true)
        }
    }
}
