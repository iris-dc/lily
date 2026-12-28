import SwiftUI

/// The attachments of a stored message: pictures and videos as `GalleryLayout` lays them out, each a thumbnail loaded
/// through the `AttachmentLoader`, and files as cards under the grid; a tap on a tile hands its `AttachmentSelection` up
/// (the tapped picture, or the first hidden one from the "+N" tile) and the transcript opens the viewer, which opens out
/// of the tile and closes back into it (`viewerHeroSource`), and a tap on a card downloads the file and hands its
/// preview up.
struct AttachmentGallery: View {
    let message: ChatMessage
    let loader: AttachmentLoader
    let own: Bool
    let alignment: Alignment
    let onTap: (AttachmentSelection) -> Void
    let onOpenFile: (URL) -> Void
    /// A file that could not be downloaded or copied for its preview.
    var onFileFailure: (any Error) -> Void = { _ in }
    @Environment(\.galleryCornerRadius) private var cornerRadius

    var body: some View {
        let media = message.media
        AttachmentColumn(items: message.attachments, alignment: alignment) { index, attachment, layout in
            tile(attachment, at: index, among: media, in: layout)
        } card: { attachment in
            FileAttachmentCard(attachment: attachment,
                               message: message,
                               loader: loader,
                               own: own,
                               onOpen: onOpenFile,
                               onFailure: onFileFailure)
        }
    }

    @ViewBuilder private func tile(_ attachment: Attachment,
                                   at index: Int,
                                   among media: [Attachment],
                                   in layout: GalleryLayout) -> some View {
        let radii = GalleryTileShape.radii(at: index, in: layout, galleryRadius: cornerRadius)
        // The "+N" tile stands for every hidden picture too.
        let heroIDs = media[index...].prefix(layout.showsOverflow(at: index) ? media.count : 1).map(\.id)
        switch attachment.kind {
        case .image:
            ImageAttachmentView(attachment: attachment, message: message, loader: loader) { select(tile: index) }
                .viewerHeroSource(for: heroIDs, radii: radii)
        case .video:
            VideoAttachmentView(attachment: attachment, message: message, loader: loader) { select(tile: index) }
                .viewerHeroSource(for: heroIDs, radii: radii)
        case .file, .unknown:
            EmptyView()
        }
    }

    private func select(tile index: Int) {
        if let selection = AttachmentSelection(message: message, tappedTile: index) { onTap(selection) }
    }
}

/// The attachments of an unsent message, from their files on the device: the pictures and videos as a grid, the files
/// as cards under it, each under the upload's ring while its bytes go up again.
struct DraftGallery: View {
    let drafts: [AttachmentDraft]
    let alignment: Alignment

    var body: some View {
        AttachmentColumn(items: drafts, alignment: alignment) { _, draft, _ in
            DraftMediaTile(draft: draft)
        } card: { draft in
            FileCard(info: FileCardInfo(fileName: draft.fileName, contentType: draft.contentType, sizeBytes: draft.sizeBytes),
                     own: true,
                     isPreparing: draft.state == .preparing) {
                if let share = draft.uploadShare { ProgressRing(progress: share) }
            }
        }
    }
}

/// The one column both galleries draw: the pictures and videos in a `GalleryGrid`, the file cards under it. The pending
/// bubble is swapped for the stored one when a send settles, and sharing the layout is what keeps that swap from moving
/// anything. `tileIndex` is the grid's index, which `AttachmentSelection(tappedTile:)` takes, not the item's position
/// among all attachments; `layout` is the grid's, so a tile needs no partition of its own.
struct AttachmentColumn<Item: GalleryItem, Tile: View, Card: View>: View {
    let items: [Item]
    let alignment: Alignment
    @ViewBuilder let tile: (_ tileIndex: Int, _ item: Item, _ layout: GalleryLayout) -> Tile
    @ViewBuilder let card: (Item) -> Card

    var body: some View {
        let partition = GalleryLayout.partition(items.map(\.kind))
        VStack(alignment: alignment.horizontal, spacing: DesignTokens.Spacing.xs) {
            if !partition.media.isEmpty {
                let layout = GalleryLayout(count: partition.media.count)
                GalleryGrid(layout: layout,
                            singleAspectRatio: items[partition.media[0]].aspectRatio,
                            alignment: alignment) { index in
                    tile(index, items[partition.media[index]], layout)
                }
            }
            ForEach(partition.files, id: \.self) { index in
                card(items[index])
                    .galleryWidth(alignment: alignment)
            }
        }
    }
}

/// A picked picture or video from its file, the video under a play badge once prepared; while its bytes go up, under
/// the upload's ring instead.
struct DraftMediaTile: View {
    let draft: AttachmentDraft

    var body: some View {
        LocalImage(url: draft.previewURL, isPreparing: draft.state == .preparing)
            .overlay {
                if let share = draft.uploadShare {
                    ProgressRing(progress: share, size: DesignTokens.Layout.downloadRingSize)
                } else if draft.kind == .video, draft.state != .preparing {
                    PlayBadge(size: DesignTokens.Layout.playBadgeSize)
                }
            }
    }
}

/// Lays tiles out as `GalleryLayout` says, at `galleryWidthFraction` of the list: one picture fits its own aspect
/// ratio within `galleryMaxHeight` (a tall one gets narrower and keeps to `alignment`), the rest are squares in a
/// two-column `Grid`, a lone last tile spanning both columns, and the last tile of a longer gallery carries "+N". The
/// tiles sit in an accent frame `galleryOutlineWidth` wide that also fills the gaps between them, rounded to
/// `\.galleryCornerRadius`; each tile is rounded to match (`GalleryTileShape`).
struct GalleryGrid<Tile: View>: View {
    let layout: GalleryLayout
    /// Width over height of the one picture a single-tile gallery shows; square when unknown.
    let singleAspectRatio: CGFloat?
    let alignment: Alignment
    @ViewBuilder let tile: (Int) -> Tile
    @Environment(\.galleryCornerRadius) private var cornerRadius

    private typealias Layout = DesignTokens.Layout

    var body: some View {
        Group {
            if layout.isSingle {
                single
            } else {
                grid
            }
        }
        .padding(Layout.galleryOutlineWidth)
        .background(Color.lilyAccent, in: .rect(cornerRadius: cornerRadius))
        .galleryWidth(alignment: alignment)
    }

    private var single: some View {
        tile(0)
            .aspectRatio(singleAspectRatio ?? 1, contentMode: .fit)
            .frame(maxHeight: Layout.galleryMaxHeight)
            .clipShape(shape(of: 0))
    }

    private var grid: some View {
        Grid(horizontalSpacing: Layout.gallerySpacing, verticalSpacing: Layout.gallerySpacing) {
            ForEach(layout.rows, id: \.self) { row in
                GridRow {
                    ForEach(row, id: \.self) { index in
                        tile(index)
                            .aspectRatio(layout.spansRow(index) ? CGFloat(GalleryLayout.columns) : 1, contentMode: .fit)
                            .overlay { if layout.showsOverflow(at: index) { overflow } }
                            .clipShape(shape(of: index))
                            .gridCellColumns(layout.spansRow(index) ? GalleryLayout.columns : 1)
                    }
                }
            }
        }
    }

    private func shape(of index: Int) -> UnevenRoundedRectangle {
        UnevenRoundedRectangle(cornerRadii: GalleryTileShape.radii(at: index, in: layout, galleryRadius: cornerRadius))
    }

    private var overflow: some View {
        Color.black.opacity(DesignTokens.Opacity.galleryOverflowScrim)
            .overlay {
                Text(AppBranding.Chat.Attachments.more(layout.hiddenCount))
                    .font(LilyTheme.Fonts.sectionTitle)
                    .foregroundStyle(.white)
            }
            .allowsHitTesting(false)
    }
}

extension EnvironmentValues {
    /// The corner radius of a gallery's frame: the bubble's when the pictures are the bubble, the quote's inside a
    /// bubble with words.
    @Entry var galleryCornerRadius: CGFloat = DesignTokens.Radius.bubble
}

extension View {
    /// `galleryWidthFraction` of the list, hugging `alignment`: what lets `QuoteStack` measure a gallery (a flexible
    /// view would answer its ideal width, next to nothing) and keeps the bubble's padding plus another sender's avatar
    /// column inside `bubbleMaxWidthFraction` on every iPhone width. The grid and the file cards share it.
    func galleryWidth(alignment: Alignment) -> some View {
        transcriptFraction(DesignTokens.Layout.galleryWidthFraction, alignment: alignment)
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        VStack(alignment: .trailing, spacing: DesignTokens.Spacing.md) {
            ForEach([1, 2, 3, 5], id: \.self) { count in
                GalleryGrid(layout: GalleryLayout(count: count), singleAspectRatio: 4 / 3, alignment: .trailing) { index in
                    Color.lilyAccent.opacity(0.3 + Double(index) * 0.15)
                }
            }
        }
        .padding()
    }
}
#endif
