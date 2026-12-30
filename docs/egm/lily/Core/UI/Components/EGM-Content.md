# Core: UI Components, rows, headers and detail pieces

Source: `lily/Core/UI/Components/` (24 of its files). Part of the directory's contract; the index and the rules all
parts share are in [EGM.md](EGM.md).

The pieces a list, a card and a detail screen are built of: avatars, rows and their dividers, titles and sections,
the detail screen's header and pinned bar, tiles and their carousel, the how-full bars, rating stars, and the heading
and controls of a section that folds.

Each piece takes plain values (a title, a symbol name, names, a ratio) or a wire model's own computed text; it is
generic over a destination where it leads somewhere, so `Core/UI` stays free of the features' navigation. This part
must never decide what a caller may do (the detail decides what stands in each slot), and never draws a how-full bar
outside its track.

## Interface

### Avatars

- `lily/Core/UI/Components/AvatarCircle.swift:AvatarCircle`: initials or a glyph in a tinted circle, with a
  person's photo over them when there is one. It takes `initials`, `systemImage`, `size`, `tint` and `photo`;
  `init(systemImage:size:tint:)` is a glyph alone.
- `lily/Core/UI/Components/AvatarCircle.swift:Tint`: what the circle stands for: `.accent` (a person),
  `.secondary` (a mark: a group, the inbox's cards, another sender), `.sport` (an event's or a tournament's type).
- `lily/Core/UI/Components/AvatarStack.swift:AvatarStack`: the first few people of a list as overlapping circles
  (`names`, `photos`, `size`).
- `lily/Core/UI/Components/String+Initials.swift:initials`: the first letters of the first two words,
  upper-cased.

### Rows, titles and sections

- `lily/Core/UI/Components/ConversationRow.swift:ConversationRow`: a row led by a medium mark: the mark, a title
  line, one caption line or several (`captions`) and a trailing slot.
- `lily/Core/UI/Components/ConversationRow.swift:AvatarRowDivider`: the divider under such a row, starting at the
  text column.
- `lily/Core/UI/Components/CaptionedTitle.swift:CaptionedTitle`: the text column of a row or tile led by a mark.
- `lily/Core/UI/Components/RowsSection.swift:RowsSection`: a section of rows under a title, or a quiet line when
  there are none; `lily/Core/UI/Components/RowsSection.swift:SectionNote` is that line.
- `lily/Core/UI/Components/ScreenTitle.swift:ScreenTitle`: the in-content title of pushed and sheet screens
  (`text`, `subtitle`); tab roots use `.navigationTitle`.
- `lily/Core/UI/Components/SectionTitle.swift:SectionTitle`: the heading of a section inside a scrolling screen,
  with an optional trailing action.
- `lily/Core/UI/Components/StatementCard.swift:StatementCard`: one plain statement on a card: an accent mark
  beside a title and a line.
- `lily/Core/UI/Components/PlaceLine.swift:PlaceLine`: a place and, when known, the distance to it (`name`,
  `distance`, `font`).
- `lily/Core/UI/Components/CardHeader.swift:CardHeader`: a card's chips and the relative time of its start
  (`startsAt`, `chips`).

### The detail screen

- `lily/Core/UI/Components/DetailHeader.swift:DetailHeader`: the centred top of a detail: the mark, the title, a
  caption and the caller's standing as a quiet chip (`symbolName`, `tint`, `title`, `caption`, `status`).
- `lily/Core/UI/Components/DetailHeader.swift:DetailTitle`,
  `lily/Core/UI/Components/DetailHeader.swift:DetailStatusChip`: its title block and its chip, for a header with a
  mark of its own.
- `lily/Core/UI/Components/DetailSection.swift:DetailSection`: a titled block of a detail.
- `lily/Core/UI/Components/DetailActionBar.swift:DetailActionBar`: the pinned bar of a detail: quiet icon actions
  leading (`icons`), the primary control trailing (`primary`).
- `lily/Core/UI/Components/DetailActionBar.swift:DetailBarPrimaryLabel`: the primary's label where icons may
  crowd it, and a capsule's wherever its word may be too long for it (`title`, `systemImage`).
- `lily/Core/UI/Components/DetailActionBar.swift:detailMorph(on:)`: animates a detail's reshuffle after a write;
  `lily/Core/UI/Components/DetailActionBar.swift:detailBarIconTransition()` is a bar icon's arrival and leave.
- `lily/Core/UI/Components/DetailBarPrimary.swift:DetailBarPrimary`: what stands in the primary slot:
  `.action`, `.chat`, `.invite` or `.none`, from `init(offersAction:canOpenChat:canInvite:)`.
- `lily/Core/UI/Components/PeopleSummaryRow.swift:PeopleSummaryRow`: the one line of a detail's People card
  (`title`, `caption`, `names`, `photos`, `titleMark`, `destination`, `identifier`).

### Tiles

- `lily/Core/UI/Components/TileCarousel.swift:TileCarousel`: a titled row of tiles with "See all" (`items`,
  `title`, `seeAll`, `seeAllIdentifier`, `identifier`, `rows`, `tileHeight`, `tile`).
- `lily/Core/UI/Components/TileCarousel.swift:TileLink`: a tile that pushes a value on the stack it is in.
- `lily/Core/UI/Components/TileCarousel.swift:TileContent`: what every tile shows: the mark, the name, the
  caption lines.
- `lily/Core/UI/Components/TileCarousel.swift:glassTile(fixedWidth:height:fillsWidth:)`: the glass surface every
  tile shares.

### How full, and how good

- `lily/Core/UI/Components/CapacityFill.swift:CapacityFill`: what a how-full bar is filled with
  (`style(isFull:isNearlyFull:)`) and how far (`share(_:)`).
- `lily/Core/UI/Components/CapacityMeter.swift:CapacityMeter`: the how-full capsule itself (`fillRatio`,
  `isFull`, `isNearlyFull`; `init(event:)`).
- `lily/Core/UI/Components/CapacityPanel.swift:CapacityPanel`: the event detail's tall how-full panel with the
  count riding on it (`fillRatio`, `text`; `init(event:)`).
- `lily/Core/UI/Components/EntriesBar.swift:EntriesBar`: the thin bar over its count (`init(event:)`,
  `init(tournament:)`).
- `lily/Core/UI/Components/RatingStars.swift:RatingStarFill`: how one star is drawn (`full`, `half`, `empty`;
  `fills(for:)`, `scale`, `symbolName`).
- `lily/Core/UI/Components/RatingStars.swift:RatingStars`: five stars for a rating (`rating`, `font`;
  `text(_:)`, `text(_:locale:)`).
- `lily/Core/UI/Components/RatingStars.swift:RatingLine`: the stars, the average and the number of reviews in one
  line (`spokenText(average:count:)`).

### A section that folds

- `lily/Core/UI/Components/FoldHeading.swift:FoldHeading`: the heading a section folds down to: its name, how
  many rows it holds and a chevron (`title`, `count`, `isOpen`, `identifier`, `turn`, `onToggle`).
- `lily/Core/UI/Components/ShowMoreControls.swift:ShowMoreControls`: "Show more" and "Show less" under a folded
  section (`hasMore`, `canShowLess`, the two identifiers, `onMore`, `onLess`).

## Invariants

### Avatars

- The tint is a meaning: accent for a person, secondary for a mark, sport for a type; a sport mark is the plain
  sport fill with a white glyph, not glass (`lily/Core/UI/Components/AvatarCircle.swift:AvatarSurface`).
- A person's photo is drawn over the initials, which stay until it arrives and when it cannot be had
  (`lily/Core/UI/Components/AvatarCircle.swift:AvatarCircle`).
- A stack draws at most `DesignTokens.Layout.peopleStackCount` circles and is hidden from assistive technology:
  the count beside it speaks (`lily/Core/UI/Components/AvatarStack.swift:AvatarStack`).
- `ConversationRow` takes a concrete `AvatarCircle`, because `AvatarRowDivider` offsets its divider by
  `DesignTokens.Layout.avatarMedium` (`lily/Core/UI/Components/ConversationRow.swift:AvatarRowDivider`).

### Rows and headers

- A card header keeps chips and the relative time on one row while they fit whole, else wraps the chips and puts
  the time under them; `badgeCapped` tells the chips which form is drawn
  (`lily/Core/UI/Components/CardHeader.swift:CardHeader`).
- A People row with a destination is a link with a chevron; without one it draws the facts alone; either way it
  is one accessibility element at least `DesignTokens.Layout.controlHeight` high
  (`lily/Core/UI/Components/PeopleSummaryRow.swift:PeopleSummaryRow`).
- What the caller is on a detail reads in the header's chip; the pinned bar holds buttons alone
  (`lily/Core/UI/Components/DetailHeader.swift:DetailStatusChip`).

### The detail's bar

- The primary slot holds the caller's own action where there is one, else the chat, else the invite, else
  nothing; the action that takes the slot is not drawn as a circle as well
  (`lily/Core/UI/Components/DetailBarPrimary.swift:DetailBarPrimary`).
- The bar is mounted through `pinnedBottomBar(_:)`; a detail with nothing to do mounts no bar
  (`lily/Core/UI/Components/DetailActionBar.swift:DetailActionBar`).
- The primary's label is the title with its glyph while both fit one line, then the title alone, then the glyph
  alone; the button carries the title as its accessibility label in every form
  (`lily/Core/UI/Components/DetailActionBar.swift:DetailBarPrimaryLabel`).
- A detail's reshuffle is one spring keyed on the value given, and none while movement is not allowed
  (`lily/Core/UI/Components/DetailActionBar.swift:DetailMorph`).

### Tiles

- A carousel draws nothing until it has an item; on a regular width it is a `TileGrid` of the first few
  (`lily/Core/UI/Components/TileCarousel.swift:TileCarousel`).
- "See all" and every tile push a value: the stack they stand on registers the destination
  (`lily/Core/UI/Components/TileCarousel.swift:TileLink`).

### How full, and how good

- A bar's share is held between nothing and the whole bar; what is no number fills nothing
  (`lily/Core/UI/Components/CapacityFill.swift:share(_:)`).
- The fill is muted when full, the secondary colour (amber) when nearly full, the accent otherwise
  (`lily/Core/UI/Components/CapacityFill.swift:style(isFull:isNearlyFull:)`).
- An entries bar draws its track only while `showsTrack` is true: a game without a limit shows its count alone
  (`lily/Core/UI/Components/EntriesBar.swift:EntriesBar`).
- The capacity panel's fill slides only while movement is allowed
  (`lily/Core/UI/Components/CapacityPanel.swift:CapacityPanel`).
- A rating is held within zero to `scale` and rounded to the nearest half before its stars are drawn
  (`lily/Core/UI/Components/RatingStars.swift:fills(for:)`).
- Stars are read aloud as the number, once: `RatingStars` and `RatingLine` are each one accessibility element
  (`lily/Core/UI/Components/RatingStars.swift:RatingLine`).

### A section that folds

- The whole heading line is the button; it tells assistive technology whether the section is open
  (`AppBranding.Fold.expanded`, `collapsed`) and carries the caller's identifier
  (`lily/Core/UI/Components/FoldHeading.swift:FoldHeading`).
- The tap is the caller's to time, and the chevron turns on the animation the caller gives (`turn`), or flips in
  one frame without one (`lily/Core/UI/Components/FoldHeading.swift:FoldChevron`).
- "Show more" and "Show less" run the caller's closures inside `withoutAnimation`, so the rows and the buttons
  change in one frame; nothing is drawn under a section that is neither folded nor grown
  (`lily/Core/UI/Components/ShowMoreControls.swift:ShowMoreControls`).

## Side Effects

- None beyond drawing and the caller's closures. `AvatarCircle` with a photo draws a `RemotePhotoView`, whose
  loading is `Core/Media`'s.
- Navigation: `TileLink`, the carousel's "See all" and `PeopleSummaryRow` push a value on the stack they are in.
- No network of its own, no disk, no log.

## Verification

- `./scripts/ci.sh unit`, under `lilyTests/UI/`: `InitialsTests.swift`, `CapacityFillTests.swift`,
  `DetailBarPrimaryTests.swift`, `LinkShareCardLabelTests.swift` (the three forms of `DetailBarPrimaryLabel`
  by the room it is given), `RatingStarFillTests.swift` (the fills and the spoken text),
  `RegularWidthLayoutTests.swift` (the grid a carousel becomes), `ListFoldTests.swift` (what a fold shows);
  `lilyTests/Coaches/FoldedSessionsSectionTests.swift` (a folded section as a feature uses it).
- `./scripts/ci.sh ui`: `lilyUITests/lilyUITests.swift` (`LilySmokeTests`) and `lilyUITests/LilyGroupsTests.swift` (cards, tiles,
  detail headers and the pinned bar on the mock world), `lilyUITests/LilyRosterTests.swift` (the People row and
  the list behind it), `lilyUITests/LilyCoachSessionsTests+Session.swift` and
  `lilyUITests/LilyUITestCase+SessionFolds.swift` (a folding section's heading),
  `lilyUITests/LilyProfileTests+Photo.swift` (a person's photo in the circle).
- The avatars' tints, the bar's morph and the fold's chevron are checked as rendered.
