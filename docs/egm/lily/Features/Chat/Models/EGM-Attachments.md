# Chat: Models, attachments

Source: `lily/Features/Chat/Models/` (`Attachment.swift`, `AttachmentKind.swift`, `AttachmentCaps.swift`,
`AttachmentDraft.swift`, `AttachmentSelection.swift`, `UploadTicket.swift`, `UploadPolicy.swift`,
`UploadProgress.swift`, `VideoExportStep.swift`, `PickedMovie.swift`, `MediaSource.swift`, `FileCardInfo.swift`,
`GalleryLayout.swift`, `GalleryTileShape.swift`, `AspectRatio.swift`). One part of the directory's contract; the
index is [`EGM.md`](EGM.md).

An attachment as the backend answers it and as a draft on its way up, the bodies and answers of the upload routes,
the byte caps of a room and the backend's ticket policy, what a picker hands the composer, and the pure layout of a
bubble's gallery and file cards.

The app never caches a presigned link, only the bytes under the attachment's id. A cap or a type the device refuses
is one the backend refuses too: the numbers are Laurel's, kept in `lily/Config/AppConfig+Attachments.swift`. A kind
this build does not know is never media: it draws as a file card.

Citations are `lily/<path>/<File>.swift:Symbol`, from the repository root.

## Interface

### On the wire

- `Attachment`: one attachment of a stored message; `url(for:)`, `refreshed(with:)`, `aspectRatio`
  [`lily/Features/Chat/Models/Attachment.swift:Attachment`].
- `AttachmentVariant` (`full`, `thumbnail`) with `fileSuffix` and `maxDecodedDimension`
  [`lily/Features/Chat/Models/Attachment.swift:AttachmentVariant`].
- `AttachmentKind` (`image`, `video`, `file`, `unknown`) with `known`, `wireName`, `isMedia`
  [`lily/Features/Chat/Models/AttachmentKind.swift:AttachmentKind`].
- `UploadRequestPayload`, `UploadTicket`, `AttachmentRef`, `AttachmentLink`: the body and answer of an upload
  ticket, one element of a send's `attachments`, and the answer of a link refresh
  [`lily/Features/Chat/Models/UploadTicket.swift:UploadTicket`].

### Drafts, caps and policy

- `AttachmentDraft`: a picture, a video or a file on its way into a message; `State`, `preparing(id:kind:fileName:)`,
  `isInFlight`, `hasFailed`, `uploadShare`, `uploadedRef`, `previewURL`, `localFiles`, `deleteLocalFiles()`,
  `uploadRequest`, `ref(attachmentID:)`, `updating(state:)`, `readyToUploadAgain(fileManager:)`, `aspectRatio`
  [`lily/Features/Chat/Models/AttachmentDraft.swift:AttachmentDraft`].
- `AttachmentCaps`: the byte caps of one room by kind; `group`, `direct`, `caps(for:)`, `maxBytes(for:)`,
  `require(sizeBytes:for:)` [`lily/Features/Chat/Models/AttachmentCaps.swift:AttachmentCaps`].
- `UploadPolicy`: the backend's checks on an upload ticket, for the mock; `check(_:caps:)`, `allows(_:for:)`
  [`lily/Features/Chat/Models/UploadPolicy.swift:UploadPolicy`].
- `UploadProgress`: the share of an upload's bytes sent, the file and its thumbnail as one total
  [`lily/Features/Chat/Models/UploadProgress.swift:UploadProgress`].
- `VideoExportStep`: one preset a video may leave the device at, with `scalesDown(_:)`
  [`lily/Features/Chat/Models/VideoExportStep.swift:VideoExportStep`].
- `MediaSource` (`image`, `video`, `file`) with `kind`, `fileName`, `ownedFile`: what a picker handed the composer
  [`lily/Features/Chat/Models/MediaSource.swift:MediaSource`].
- `PickedMovie`: a video from the Photos picker as a `Transferable`
  [`lily/Features/Chat/Models/PickedMovie.swift:PickedMovie`].

### Gallery and cards

- `GalleryLayout`: how a bubble lays out its pictures and videos; `partition(_:)`, `maxTiles`, `columns`,
  `isSingle`, `shownCount`, `hiddenCount`, `rows`, `spansRow(_:)`, `showsOverflow(at:)`, `outerCorners(of:)`;
  `TileCorners` [`lily/Features/Chat/Models/GalleryLayout.swift:GalleryLayout`].
- `GalleryTileShape`: the corner radii of a gallery tile
  [`lily/Features/Chat/Models/GalleryTileShape.swift:GalleryTileShape.radii(at:in:galleryRadius:)`].
- `AttachmentSelection`: what a tap on a gallery tile opens in the viewer
  [`lily/Features/Chat/Models/AttachmentSelection.swift:AttachmentSelection`].
- `FileCardInfo`: a file card's name, size and glyph; `VideoCaption.duration(_:)`: a video tile's length
  [`lily/Features/Chat/Models/FileCardInfo.swift:FileCardInfo`].
- `AspectRatio.of(width:height:)`: width over height from two optional hints
  [`lily/Features/Chat/Models/AspectRatio.swift:AspectRatio.of(width:height:)`].

## Invariants

### Stored attachments

- A thumbnail's link falls back to the full object when the attachment has no thumbnail
  [`lily/Features/Chat/Models/Attachment.swift:Attachment.url(for:)`].
- `refreshed(with:)` replaces the two links and the expiry and nothing else
  [`lily/Features/Chat/Models/Attachment.swift:Attachment.refreshed(with:)`].
- The cache's file of a thumbnail carries `thumbnailFileSuffix` (`.thumb`); a full object carries none
  [`lily/Features/Chat/Models/Attachment.swift:AttachmentVariant.fileSuffix`;
  `lily/Config/AppConfig+Attachments.swift:thumbnailFileSuffix`].
- A picture is decoded at most at its variant's `maxDecodedDimension` (2048 full, 512 thumbnail), by the variant a
  view asked for, even when the loader hands over the full object
  [`lily/Features/Chat/Models/Attachment.swift:AttachmentVariant.maxDecodedDimension`].
- `AttachmentKind` is a `WireNamedKind`: an unknown kind keeps its name, is no media and is capped like a file
  [`lily/Features/Chat/Models/AttachmentKind.swift:AttachmentKind.isMedia`].

### Drafts

- `clientAttachmentID` is chosen once on the device; the ticket's `attachmentId` is what the send names
  [`lily/Features/Chat/Models/AttachmentDraft.swift:AttachmentDraft.ref(attachmentID:)`].
- A file name is cut on the device to `fileNameMaxLength` (255) wire units
  [`lily/Features/Chat/Models/AttachmentDraft.swift:AttachmentDraft.init(clientAttachmentID:kind:fileURL:thumbnailURL:contentType:sizeBytes:thumbnailSizeBytes:fileName:width:height:durationSeconds:state:)`;
  `lily/Config/AppConfig+Attachments.swift:fileNameMaxLength`].
- A preparing slot is a placeholder with no file behind it; `isInFlight` is true while preparing or uploading
  [`lily/Features/Chat/Models/AttachmentDraft.swift:AttachmentDraft.preparing(id:kind:fileName:)`].
- The upload request names a thumbnail only when the draft has a thumbnail size, and always as `image/jpeg`
  [`lily/Features/Chat/Models/AttachmentDraft.swift:AttachmentDraft.uploadRequest`].
- `ref(attachmentID:)` says `hasThumbnail` by whether the draft has a thumbnail file
  [`lily/Features/Chat/Models/AttachmentDraft.swift:AttachmentDraft.ref(attachmentID:)`].
- `readyToUploadAgain` throws `.attachmentFilesGone` when the file itself is gone, and answers the draft without its
  thumbnail when that alone is [`lily/Features/Chat/Models/AttachmentDraft.swift:AttachmentDraft.readyToUploadAgain(fileManager:)`].
- `deleteLocalFiles()` removes the file and the thumbnail; a file already gone is nothing
  [`lily/Features/Chat/Models/AttachmentDraft.swift:AttachmentDraft.deleteLocalFiles()`].

### Caps and policy

- A direct conversation takes `direct` caps (its own video and file caps, the group's picture cap); every other room
  takes `group` caps [`lily/Features/Chat/Models/AttachmentCaps.swift:AttachmentCaps.caps(for:)`;
  `lily/Config/AppConfig+Attachments.swift:directVideoMaxBytes`].
- `require(sizeBytes:for:)` is the one over-cap verdict: `.attachmentTooLarge` carrying the room's caps, so the popup
  names that room's numbers [`lily/Features/Chat/Models/AttachmentCaps.swift:AttachmentCaps.require(sizeBytes:for:)`].
- `UploadPolicy.check` judges in this order: a positive size (`.attachmentUploadFailed`); the kind's cap; a thumbnail
  only on media (`.attachmentUploadFailed`) and within `thumbnailMaxBytes` (`.attachmentTooLarge`); the content type
  (`.attachmentTypeNotAllowed`) [`lily/Features/Chat/Models/UploadPolicy.swift:UploadPolicy.check(_:caps:)`].
- A picture's and a video's content type must be on its list; a file may be anything; an unknown kind is refused
  [`lily/Features/Chat/Models/UploadPolicy.swift:UploadPolicy.allows(_:for:)`;
  `lily/Config/AppConfig+Attachments.swift:imageContentTypes`].
- An upload's share never runs backwards and never passes 1; a total of zero is 1
  [`lily/Features/Chat/Models/UploadProgress.swift:UploadProgress.share(thumbnailSent:)`].
- A preset scales a clip down only when the clip's picture is at least the preset's frame on both sides; a preset
  without a frame never does [`lily/Features/Chat/Models/VideoExportStep.swift:VideoExportStep.scalesDown(_:)`].

### Pickers

- A picked video is copied into the folder of unsent files inside the import closure, the only place the picker's
  file is readable [`lily/Features/Chat/Models/PickedMovie.swift:PickedMovie.transferRepresentation`].
- The composer owns and removes only a video's file (`ownedFile`); a file is the importer's security-scoped URL and
  a picture is bytes [`lily/Features/Chat/Models/MediaSource.swift:MediaSource.ownedFile`].

### Gallery and cards

- Pictures and videos are tiles, files and unknown kinds are cards under the grid (`partition`)
  [`lily/Features/Chat/Models/GalleryLayout.swift:GalleryLayout.partition(_:)`].
- One tile fills the gallery at its own aspect ratio; two sit side by side; three or four form a two-column grid, a
  lone tile in the last row spanning both columns; more than four show the first four with "+N" on the last
  [`lily/Features/Chat/Models/GalleryLayout.swift:GalleryLayout.spansRow(_:)`].
- A tile's outer corners follow the gallery's frame, inset by the outline's width; corners that meet another tile
  take `galleryInnerCornerRadius` [`lily/Features/Chat/Models/GalleryTileShape.swift:GalleryTileShape.radii(of:galleryRadius:)`].
- A tap on a tile opens the message's media in the gallery's order at the tapped one, or at the first hidden one
  from the "+N" tile; a message without media, or a tile that is not drawn, opens nothing
  [`lily/Features/Chat/Models/AttachmentSelection.swift:AttachmentSelection.init(message:tappedTile:)`].
- A file card's name drops control characters and `fileNameDroppedScalars`, and falls back to the kind's word
  [`lily/Features/Chat/Models/FileCardInfo.swift:FileCardInfo.shownName(_:)`;
  `lily/Config/AppConfig+Attachments.swift:fileNameDroppedScalars`].
- A file card's glyph follows the type of the name's extension when the system declares it, else the content type
  unless it is the generic octet stream [`lily/Features/Chat/Models/FileCardInfo.swift:FileCardInfo.type(contentType:fileName:)`].
- An aspect ratio is `nil` when either hint is missing or not positive
  [`lily/Features/Chat/Models/AspectRatio.swift:AspectRatio.of(width:height:)`].

## Side Effects

- Disk: `PickedMovie`'s import copies the picker's file into `UnsentFiles.defaultDirectory`;
  `AttachmentDraft.deleteLocalFiles()` removes a draft's files
  [`lily/Features/Chat/Models/PickedMovie.swift:PickedMovie`].
- Everything else is pure: no network, log, navigation or store.

## Verification

Unit tests (`lilyTests/Chat/`): `AttachmentCodingTests.swift`, `AttachmentVariantTests.swift`,
`AttachmentCapsTests.swift`, `UploadPolicyTests.swift`, `UploadProgressTests.swift`, `AttachmentUploadAgainTests.swift`,
`AttachmentSelectionTests.swift`, `GalleryLayoutTests.swift`, `FileAttachmentCardTests.swift`,
`MessageDraftAttachmentTests.swift`, `AttachmentComposerModelTests.swift`, `AttachmentComposerModelKindTests.swift`,
`AttachmentComposerModelGateTests.swift`, `VideoPreparerTests.swift`, `MockChatRepositoryAttachmentTests.swift`,
`UnsentFilesTests.swift`.

UI tests (`lilyUITests/`): `LilyChatTests+Attachments.swift`, `LilyChatTests+Video.swift`,
`LilyChatTests+Viewer.swift`.
