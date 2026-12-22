import SwiftUI

/// Which of a coach's photos is open full screen: the place in their order.
struct ViewedCoachPhoto: Identifiable, Hashable {
    let place: Int
    var id: Int { place }
}

/// The first of a coach's photos behind the top of their page: across the whole width, up under the bar, fading
/// out into the page before the circle's lower half. A tap opens the photos full screen.
struct CoachCover: View {
    let photo: CoachPhoto
    let total: Int
    /// The safe area above the page's content, which the cover reaches up into.
    let topInset: CGFloat
    /// The page's width, which the cover spans: with the height, what its decode is sized to.
    let width: CGFloat
    let onOpen: () -> Void

    private var height: CGFloat { DesignTokens.Layout.coachCoverHeight + topInset }

    var body: some View {
        RemotePhotoView(photo: photo.photo,
                        variant: .full,
                        side: photo.longestSide(filling: CGSize(width: width, height: height)))
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .clipped()
            .overlay(alignment: .top) {
                LinearGradient(colors: [Color.black.opacity(DesignTokens.Opacity.coverScrim), .clear],
                               startPoint: .top,
                               endPoint: .bottom)
                    .frame(height: topInset + DesignTokens.Layout.coachCoverScrim)
            }
            .mask {
                LinearGradient(stops: [.init(color: .black, location: 0),
                                       .init(color: .black, location: DesignTokens.Opacity.coverFadeStart),
                                       .init(color: .clear, location: 1)],
                               startPoint: .top,
                               endPoint: .bottom)
            }
            .contentShape(.rect)
            .onTapGesture(perform: onOpen)
            .offset(y: -topInset)
            .accessibilityElement()
            .accessibilityLabel(AppBranding.Photos.photoNumber(1, of: total))
            .accessibilityAddTraits([.isImage, .isButton])
            .accessibilityIdentifier(AccessibilityIdentifiers.coachPageCover)
    }
}

/// Over a cover the bar holds no title: the name stands large right under the photo. The title comes into the
/// bar once the cover has scrolled away under it.
private struct CoverBarTitle: ViewModifier {
    let title: String
    let hasCover: Bool
    @State private var isPastCover = false

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top > DesignTokens.Layout.coachCoverNameDepth
            } action: { _, isPast in
                isPastCover = isPast
            }
            .toolbar {
                if hasCover {
                    ToolbarItem(placement: .principal) {
                        Text(title)
                            .font(.headline)
                            .opacity(isPastCover ? 1 : 0)
                            .animation(.easeInOut(duration: DesignTokens.Duration.fast), value: isPastCover)
                            .accessibilityHidden(!isPastCover)
                    }
                }
            }
    }
}

extension View {
    /// On a page's scroll view: the bar's title stays out while the page's cover is under the bar.
    func coverBarTitle(_ title: String, hasCover: Bool) -> some View {
        modifier(CoverBarTitle(title: title, hasCover: hasCover))
    }
}

/// The coach's photos after the cover as a row of small squares that scrolls sideways, edge to edge; a tap opens
/// the photos full screen at that one. Nothing is drawn for a coach with one photo or none.
struct CoachPhotoStrip: View {
    let photos: [CoachPhoto]
    let onOpen: (Int) -> Void
    private static let tile = CGSize(width: DesignTokens.Layout.coachStripTile, height: DesignTokens.Layout.coachStripTile)

    var body: some View {
        if photos.count > 1 {
            ScrollView(.horizontal) {
                HStack(spacing: DesignTokens.Layout.photoTileGap) {
                    ForEach(Array(photos.enumerated()).dropFirst(), id: \.element.id) { place, photo in
                        Button { onOpen(place) } label: {
                            RemotePhotoView(photo: photo.photo, side: photo.longestSide(filling: Self.tile))
                                .frame(width: Self.tile.width, height: Self.tile.height)
                                .clipShape(.rect(cornerRadius: DesignTokens.Layout.photoTileCorner))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(AppBranding.Photos.photoNumber(place + 1, of: photos.count))
                        .accessibilityIdentifier(AccessibilityIdentifiers.coachPagePhoto(place))
                    }
                }
            }
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, DesignTokens.Layout.detailMargin, for: .scrollContent)
            .padding(.horizontal, -DesignTokens.Layout.detailMargin)
        }
    }
}

/// A coach's photos full screen over their page, and the report of one: the cover goes down first and the report
/// sheet comes up after it, since a sheet cannot rise from under a cover.
private struct CoachPhotoViewing: ViewModifier {
    let coach: Coach?
    @Binding var viewing: ViewedCoachPhoto?
    /// Whether the caller may report a photo of this coach.
    let canReport: Bool
    let report: (ReportTarget) -> Void
    @State private var toReport: ReportTarget?

    func body(content: Content) -> some View {
        content.fullScreenCover(item: $viewing, onDismiss: reportIfAsked) { viewed in
            if let coach {
                PhotoViewer(photos: coach.photos.map { PhotoViewer.Item(photo: $0.photo, aspect: $0.aspect) },
                            index: min(viewed.place, max(coach.photos.count - 1, 0)),
                            onReport: canReport ? { place in ask(toReport: place, of: coach) } : nil)
            }
        }
    }

    private func ask(toReport place: Int, of coach: Coach) {
        guard coach.photos.indices.contains(place) else { return }
        toReport = .coachPhoto(coach.photos[place], of: coach.id)
        viewing = nil
    }

    private func reportIfAsked() {
        guard let target = toReport else { return }
        toReport = nil
        report(target)
    }
}

extension View {
    /// On a coach's page: their photos open full screen while `viewing` names one.
    func coachPhotoViewer(of coach: Coach?,
                          viewing: Binding<ViewedCoachPhoto?>,
                          canReport: Bool,
                          report: @escaping (ReportTarget) -> Void) -> some View {
        modifier(CoachPhotoViewing(coach: coach, viewing: viewing, canReport: canReport, report: report))
    }
}
