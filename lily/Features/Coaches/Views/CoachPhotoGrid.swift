import SwiftUI

/// A coach's photos as tiles in three columns: the stored ones in their order, the pictures on their way in after
/// them, the tile that adds one while there is a place left, and, on the page that manages them, the places still
/// free. The first tile wears "Cover". A stored tile is held for its menu ("Make it the cover", "Remove") or
/// dragged onto another to take its place; a picture still uploading fills in under a line, and one that failed
/// offers another try. Nothing spins.
///
/// A tile is carried by the grid's own gesture, not the system's drag: a system drag armed under a context menu
/// keeps the app from ever idling while the menu is up.
struct CoachPhotoGrid: View {
    let model: CoachPhotosModel
    /// Whether the free places are drawn: on the page of ten places, not in the become-a-coach flow.
    var showsFreePlaces = true
    /// Opens the library or the camera; `nil` hides the tile that adds.
    let onAdd: ((CoachPhotoStep) -> Void)?

    fileprivate typealias Copy = AppBranding.Photos
    /// The stored tiles' frames in the grid's space, by photo: where a carried tile may land.
    @State private var frames: [String: CGRect] = [:]
    @GestureState private var lift: PhotoLift?
    @Environment(\.motion) private var motion
    private static let space = "coach-photo-grid"
    private static let tile = CGSize(width: DesignTokens.Layout.coachPhotoTileSide,
                                     height: DesignTokens.Layout.coachPhotoTileSide)
    private let columns = Array(repeating: GridItem(.flexible(), spacing: DesignTokens.Layout.photoTileGap),
                                count: DesignTokens.Layout.coachPhotoColumns)

    var body: some View {
        LazyVGrid(columns: columns, spacing: DesignTokens.Layout.photoTileGap) {
            ForEach(Array(model.stored.enumerated()), id: \.element.id) { place, photo in
                storedTile(photo, place: place)
            }
            ForEach(Array(model.pending.enumerated()), id: \.element.id) { index, item in
                pendingTile(item, place: model.stored.count + index)
            }
            if model.placesLeft > 0, let onAdd {
                AddPhotoTile(offersCamera: model.offersCamera, onAdd: onAdd)
                if showsFreePlaces {
                    ForEach(0..<(model.placesLeft - 1), id: \.self) { _ in FreePlaceTile() }
                }
            }
        }
        .coordinateSpace(.named(Self.space))
        // A new order, a removal and a landed upload are not the finger's own move: they slide only where
        // things may move.
        .animation(orderAnimation, value: model.stored.map(\.id))
        .animation(orderAnimation, value: model.pending.map(\.id))
    }

    private var orderAnimation: Animation? {
        motion.allowsMovement ? .easeInOut(duration: DesignTokens.Duration.fast) : nil
    }

    private func storedTile(_ photo: CoachPhoto, place: Int) -> some View {
        let isLifted = lift?.id == photo.id
        return PhotoTile(isCover: place == 0) {
            RemotePhotoView(photo: photo.photo, side: photo.longestSide(filling: Self.tile))
        }
        .contextMenu {
            // Off while a write is out: a second one would be dropped without a word.
            if place > 0 {
                Button(Copy.makeCover, systemImage: DesignTokens.Symbols.makeCover) {
                    Task { await model.makeCover(photo.id) }
                }
                .disabled(model.holdsOrder)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachPhotoMakeCover)
            }
            Button(Copy.removeOne, systemImage: DesignTokens.Symbols.removePhoto, role: .destructive) {
                Task { await model.remove(photo.id) }
            }
            .disabled(model.isWriting)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachPhotoRemove)
        }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: { frames[photo.id] = $0 }
        .scaleEffect(isLifted ? DesignTokens.Layout.liftedTileScale : 1)
        .offset(isLifted ? lift?.translation ?? .zero : .zero)
        .zIndex(isLifted ? 1 : 0)
        .animation(.easeOut(duration: DesignTokens.Duration.fast), value: isLifted)
        .simultaneousGesture(carry(photo.id), isEnabled: model.stored.count > 1 && !model.holdsOrder)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Copy.photoNumber(place + 1, of: model.count))
        .accessibilityValue(place == 0 ? Copy.cover : "")
        .accessibilityAddTraits(.isImage)
        // The order without carrying a tile: VoiceOver's actions on the photo.
        .accessibilityActions {
            if place > 0, !model.holdsOrder {
                Button(Copy.moveEarlier) { Task { await model.step(photo.id, by: -1) } }
            }
            if place < model.stored.count - 1, !model.holdsOrder {
                Button(Copy.moveLater) { Task { await model.step(photo.id, by: 1) } }
            }
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.coachPhotoTile(place))
    }

    @ViewBuilder
    private func pendingTile(_ item: PendingCoachPhoto, place: Int) -> some View {
        let isWaiting = item.state != .ready
        PhotoTile(isCover: place == 0 && item.state == .ready) {
            if let preview = item.preview {
                Image(uiImage: preview)
                    .resizable()
                    .scaledToFill()
                    .opacity(isWaiting ? DesignTokens.Opacity.uploadingTile : 1)
            }
        }
        .overlay(alignment: .bottom) {
            if case .uploading(let share) = item.state {
                ProgressLine(progress: share, label: Copy.uploading)
                    .padding(DesignTokens.Spacing.sm)
            }
        }
        .overlay {
            if item.state == .failed { retryButton(item, place: place) }
        }
        .contextMenu {
            if item.state == .ready, place > 0 {
                Button(Copy.makeCover, systemImage: DesignTokens.Symbols.makeCover) { model.makePendingCover(item.id) }
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachPhotoMakeCover)
            }
            if item.state != .queued {
                Button(Copy.removeOne, systemImage: DesignTokens.Symbols.removePhoto, role: .destructive) {
                    model.discard(item.id)
                }
                .accessibilityIdentifier(AccessibilityIdentifiers.coachPhotoRemove)
            }
        }
        // A container, so the tile's line, its retry and its "Cover" keep their own identifiers.
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachPhotoTile(place))
    }
}

private extension CoachPhotoGrid {
    /// A short hold lifts the tile and the finger carries it; let go over another photo, it takes that place.
    func carry(_ id: String) -> some Gesture {
        LongPressGesture(minimumDuration: AppConfig.Media.reorderHold)
            .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.space)))
            .updating($lift) { value, state, _ in
                guard case .second(true, let drag) = value else { return }
                state = PhotoLift(id: id, translation: drag?.translation ?? .zero)
            }
            .onEnded { value in
                guard case .second(true, let drag?) = value else { return }
                let target = PhotoLift(id: id).target(at: drag.location, among: model.stored.map(\.id), frames: frames)
                if let target { Task { await model.move(id, before: target) } }
            }
    }

    /// A failed tile is one button: another try with the same picture.
    func retryButton(_ item: PendingCoachPhoto, place: Int) -> some View {
        Button {
            Task { await model.retry(item.id) }
        } label: {
            Label(Copy.tryAgain, systemImage: DesignTokens.Symbols.retryUpload)
                .labelStyle(.stacked)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachPhotoRetry(place))
    }
}

/// A square tile with the page's corner; the first of a coach's photos wears "Cover".
private struct PhotoTile<Content: View>: View {
    let isCover: Bool
    @ViewBuilder let content: () -> Content

    var body: some View {
        Color.primary.opacity(DesignTokens.Opacity.progressTrack)
            .aspectRatio(1, contentMode: .fit)
            .overlay { content() }
            .clipShape(.rect(cornerRadius: DesignTokens.Layout.photoTileCorner))
            .overlay(alignment: .topLeading) {
                if isCover {
                    Text(AppBranding.Photos.cover)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, DesignTokens.Spacing.sm)
                        .padding(.vertical, DesignTokens.Spacing.xs / 2)
                        .background(Color.lilyAccent, in: .capsule)
                        .padding(DesignTokens.Spacing.xs)
                        .accessibilityIdentifier(AccessibilityIdentifiers.coachPhotoCover)
                }
            }
            .contentShape(.rect(cornerRadius: DesignTokens.Layout.photoTileCorner))
    }
}

/// The tile that adds a photo: the library at a tap, or a choice between the library and the camera where the
/// device has one.
private struct AddPhotoTile: View {
    let offersCamera: Bool
    let onAdd: (CoachPhotoStep) -> Void

    var body: some View {
        Group {
            if offersCamera {
                Menu {
                    Button(AppBranding.Photos.chooseFromLibrary, systemImage: DesignTokens.Symbols.photoLibrary) {
                        onAdd(.library)
                    }
                        .accessibilityIdentifier(AccessibilityIdentifiers.coachPhotosLibrary)
                    Button(AppBranding.Photos.takePhoto, systemImage: DesignTokens.Symbols.camera) { onAdd(.camera) }
                        .accessibilityIdentifier(AccessibilityIdentifiers.coachPhotosCamera)
                } label: {
                    face
                }
            } else {
                Button { onAdd(.library) } label: { face }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(AppBranding.Photos.addOne)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachPhotosAdd)
    }

    private var face: some View {
        DashedPlace(opacity: DesignTokens.Opacity.cropRing / 2)
            .overlay {
                Image(systemName: DesignTokens.Symbols.addPhoto)
                    .font(.title2)
                    .foregroundStyle(Color.lilyInk)
            }
            .contentShape(.rect(cornerRadius: DesignTokens.Layout.photoTileCorner))
    }
}

/// A place no photo stands in yet.
private struct FreePlaceTile: View {
    var body: some View {
        DashedPlace(opacity: DesignTokens.Opacity.emptyPlace)
            .accessibilityHidden(true)
    }
}

private struct DashedPlace: View {
    let opacity: Double

    var body: some View {
        RoundedRectangle(cornerRadius: DesignTokens.Layout.photoTileCorner)
            .strokeBorder(Color.primary.opacity(opacity),
                          style: StrokeStyle(lineWidth: DesignTokens.Layout.hairline, dash: DesignTokens.Layout.placeDash))
            .aspectRatio(1, contentMode: .fit)
    }
}
