# Photos

Dated engineering notes for profile photos and a coach's photos: how a picture is made small, uploaded, delivered and
drawn. Rules that apply in every session are in `AGENTS.md`; this file holds the decisions, the why and the evidence.
The wire contract shared with Laurel and rose is `~/.claude/projects/<project>/groups-plan/avatars-photos-plan.md`;
the deck the owner chose from is `groups-plan/avatars-photos-ideas/avatars-photos-ideas.pdf`.

## 2026-12-22: profile photos and up to ten photos per coach

**The owner's choices (the deck's codes).** A1 the profile's own circle opens the photo; B2 a Photo page (library,
camera, remove); B3 move and pinch inside a round opening; C1 the corner button, C2 chats and rosters, C4 the Chats
list (C3, tap to see a person's photo large, was not chosen); D4 a coach's first photo as a cover fading into the page,
the circle over its lower edge, the rest as a strip of squares; E1 Find's card keeps the portrait alone; F1 a page of
ten places, carried into order, the first being the cover; F3 a step in the become-a-coach flow; F4 hold a photo for
"Make it the cover" and "Remove"; G1 a full-screen viewer swiped through; G2 report a photo; G4 no photos, the page
as before; H3 "Sharp" sizes; I2 delivery through a CDN. With the same message: the content screens' background made
"more like the one from PDF" (see `design-and-ui.md`, 2026-12-22).

**Readings that are mine, told to the owner, not confirmed by them.** "G4, G4" was read as G3 and G4 (a tile fills in
while its picture uploads, a failed one offers another try). The circle on a coach is the account's profile photo, not a
photo of the coach's own set. A guest sees photos wherever a guest sees names. Every photo has a small copy for lists.

**Sizes (H3).** `PhotoSpec` (`Core/Media/Models`): a profile photo is the framed square at 1024 px with a 256 px copy;
a coach's photo keeps its shape within 2048 px with a 512 px copy; JPEG at 0.85, never enlarged. Caps the device and
Laurel both hold: 1 MiB and 100 KiB for a profile photo, 5 MiB and 200 KiB for a coach's (`AppConfig.Media`). Measured
on a 12 MP sample with `sips` (JPEG q80; HEIC is about a third): 256 px 12 KB, 512 px 28 KB, 1024 px 74 KB, 2048 px at
q85 340 KB. A circle draws the small copy unless it is larger than the copy's pixels (`AvatarCircle.photoVariant`).

**Upload.** `ImagePhotoPreparer` decodes at the size it needs (`ImageFile.downsampled`, never the full bitmap), cuts the
framed part (`CropFrame.unitRect`, the opening's square in the picture's unit square), encodes both files into the
temporary directory and reports `PreparedPhoto`. The frame is given in the picture as it is seen, so the working side
is taken from the upright size (`ImageFile.uprightSize`: a portrait shot is stored on its side with an orientation
tag, and measured against the stored size its middle square came out at 768 px, not 1024). The page a pick is framed
on decodes it without the 16 MP cap that guards pictures somebody else sent (`ImageFile.load(_ data:)`): a default
24 MP iPhone shot was refused as unreadable under it. `PhotoSender` asks the route for a ticket (the two sizes in the body, so Laurel
refuses a size before any byte moves), `URLSessionPhotoUploader` PUTs the small copy and then the photo to the
presigned targets (`PresignedPut`, shared with chat attachments) over a session of its own that does not wait for a
connection and gives up after `AppConfig.Media.uploadTimeout` (the photo's page stands locked meanwhile, so no
connection is told at once), and the upload's id goes to the write that makes it a stored photo. An upload lands under `incoming/` and is not reachable by anyone; Laurel copies it under `public/` only
when the write confirms it (JPEG magic bytes, the declared size, the uploader). A refused PUT is `.photo(.uploadFailed)`;
the log line carries the upload's id and the status, never the address.

**Delivery (I2).** A stored photo is two addresses (`RemotePhoto.url`, `thumbUrl`) on the media CDN, public by address:
no token, random ids, nothing lists them. An address never changes what it serves (a new photo has a new address), so
`DiskPhotoCache` keeps bytes by the address's SHA-256 for good under an LRU budget (`LRUFiles`, shared with the
attachment cache) and `CachedPhotoLoader` holds decoded images in memory by address and side, within a budget of bytes
(`memoryCacheBytes`: a full-screen photo is some ten megabytes). A file on its way to the disk is one arrival per
address, whichever sides are asked for, so a bubble and a row never download the same photo twice. A photo just
uploaded is kept under its new addresses (`keep(_:as:)`), announced before the first wait and the small copy first,
so the view that asks at once waits for the copy and the device that set a photo never downloads it. A cached file
that will not decode is dropped and fetched once more; a refused download is a warning with the status and the
file's name. A photo that fills a frame of another shape is decoded for its own longest side
(`CoachPhoto.longestSide(filling:)`), or a wide cover was drawn from too few pixels. `RemotePhotoView` draws from memory in its first frame when it can and fades in what arrives;
until then, and when a photo cannot be had, whatever the caller put under it shows (the initials). Nothing spins.

**People.** `avatar` rides on every payload that names a person (`Profile`, `UserProfile`, `EventParticipant`,
`GroupMember`, `Counterpart`, `Coach`), absent for someone without one; Laurel resolves it when it answers, from the
account, so a new photo needs no fan-out. A chat message carries none: the bubble's circle takes its sender's photo from
the room's roster (`ChatTimeline.rows`). `AvatarCircle(photo:)` draws it over the initials with a light hairline rim, so
photos in a stack part as the glass circles do (`AvatarStack`, `PeopleSummaryRow`).

**The profile's photo.** The circle on the profile wears a camera badge (`ProfilePhotoButton`) and pushes the Photo
page on the profile sheet's own stack: the library (`PhotosPicker` inline, a pushed page), the camera and the framing
page are pages too, one layer of sheets kept. `ProfilePhotoModel` walks pick → frame → prepare → upload → set and
shows the upload's share on a line (`ProgressLine`); `ProfileStore+Photo` settles the writes like every write of the
profile (a lost answer is read back and recognised by the upload's id in the photo's address; the route's fallbacks
`.photo(.uploadFailed)` and `.photo(.updateFailed)` count as outcome-unknown). A photo set or removed makes the
caller's own coach stale (`onPhotoChanged`, beside `onRenamed`): the coach wears the account's circle. The library's
read ends with its page, and a picture is framed only while the library or the camera still stands over the photo's
page, whose depth is taken when it opens one (an appearance is also what a called-off swipe back looks like).

**A coach's photos.** `CoachPhotosModel` uploads one picture at a time in the order picked and adds each to the coach
through `MyCoachStore+Photos` (each write answers the whole coach, a lost answer is read off the own coach). The page
of ten places (`CoachPhotosScreen`, `CoachPhotoGrid`) hangs off the coach profile editor's Photos row. In the
become-a-coach flow there is no coach yet: uploads wait as ready tiles (`defersAdding`) and `addReady()` adds them once
the flow has stored the coach; a picture that did not make it is told once, with where to add it later, and never undoes
the coach. A tile whose add was refused is settled by why (`CoachPhotoWriting.addPhoto` answers a `Result`): where
the answer never came the upload stands and another try sends the add alone, so the coach never holds a picture
twice; a refusal spent the upload and another try sends the picture anew; where no more fit the tile goes. The
order is held while a write of it is out or a picture is landing (the set an order must name is changing), and an
order refused over a changed set reads the coach again. What is on its way goes with the session (`sessionDidEnd`)
and with a flow that is left (`abandon`). The flow's photos step is left once its pictures are up, so the last
look never shows a button that waits without a word. `MeResponse.photosEnabled` (`MeStore.photosEnabled`, `AppDependencies.offersPhotos`) keeps all of it off
against a backend without the bucket: no badge, no row, no step.

**Carrying a tile is the grid's own gesture, not the system's drag.** With `.draggable` and `.contextMenu` on one tile
the app never idled while the menu was up: XCUITest waited its full 60 s before and after every step under the menu
("App animations complete notification not received"; `testACoachAddsPhotosMakesOneTheCoverAndRemovesOne` took over
four minutes, and 60 s with the drag removed). A hold of `AppConfig.Media.reorderHold` (0.2 s, under the system's hold
for a menu) lifts the tile, the finger carries it, and let go over another photo it takes that place (`PhotoLift`); a
hold that stays opens the menu. VoiceOver changes the order with "Move earlier" and "Move later" on the photo.

**The coach's page (D4).** `CoachCover` draws the first photo across the width up under the bar, masked out into the
page before the circle's lower half, with a shade at its top so the bar and the status bar read over any photo; the
bar holds no title while the cover is under it (`coverBarTitle`: the name stands large right below) and takes it once
the cover has scrolled away. `CoachPhotoStrip` is the rest; a tap opens `PhotoViewer` as a full-screen cover (from a
tab's stack only), and a report asked there is raised after the cover is down, since a sheet cannot rise from under it.

**Mocks.** `MockPhotoStore` is the mock world's bucket: tickets, the mock uploader's bytes, publishing, and drawn
stand-ins (`MockPhotoArt`) for two people in three and two coaches in three, so photos and initials are seen side by
side. The caller has no photo until they set one. The mocks keep Laurel's rules: the eleventh photo is refused, an
upload that never arrived is not found, a repeat answers what is stored, an order must name exactly the photos held.

**Evidence.** Unit suites `lilyTests/Media/*`, `lilyTests/Profile/ProfilePhoto*Tests`, `lilyTests/Coaches/CoachPhoto*Tests`
and `CoachWizardPhotosTests`; UI tests `LilyProfileTests+Photo`, `LilyCoachesTests+Photos`, `LilyCoachSetupTests+Photos`
on the iPhone simulator with the library's pick stood in for (`-mock-attachment-picker`). Screens judged from
simulator screenshots by a separate agent; its first pass found the framing ring gone once the picture was zoomed (the
shade and the ring were laid out at the picture's size, not the opening's) and the bar unreadable over a cover, both
fixed and re-shot the same day.

**Review, the same day.** Three review agents read the change by slice (the media core, the profile photo and the
people surfaces, a coach's photos). Fixed from their findings, most with a test: the two decoding bugs above, one
download per address, the upload announced before the first wait, the retry that could add a photo twice, pending
pictures that survived a sign-out or a flow left, the library's read outliving its page, the order sent under a
landing photo, the own coach's circle after a photo change, mock rosters without photos and a deleted account with
one, the corner button's 36 pt hit area (now 44), and the content glow's ripple, which was judged on a frozen frame
and would have clipped at a crest (`contentSwing`). Left as they are: a profile opened from a row draws initials
until it has loaded; `picked` keeps the pick's bytes until the sheet goes.

**Open.** The UI test of the carry and of "Make it the cover" would pass with either broken (a tile is told from
another by place only; the change of places was checked on screenshots, `21-photos-two` against `21b-after-carry`).
A person's profile photo has no report in the app (an operator can remove one); the viewer does not zoom;
the camera and the system library were not exercised on a device; the privacy pages do not name photos yet; the new
strings owe a native read in six languages; the carry gesture is checked on the simulator only.
(Open list superseded 2026-12-22 by the follow-up below, which closes what a simulator can close.)

## 2026-12-22, follow-up: what was left undone or unchecked

The owner asked for everything on the Open list to be done or verified.

**A person's profile photo can be reported.** `ReportTarget.avatar(of:)` (wire `avatar`, the target is the person,
no room): Laurel takes it from any signed-in caller but the person, and answers `PHOTO_NOT_FOUND` when no photo is
shown now. No shared group or game is needed, unlike a report of a person: a profile and its photo are readable by
anyone signed in already. Offered in two places: the bar's menu on another person's profile (`UserProfileView`, there
only while the profile shows a photo) and a hold on the circle of a coach's page (`ReportablePhoto`, which also makes
the circle a VoiceOver element with the report as its action). A `PHOTO_NOT_FOUND` answered to a report is its own
failure, `.photo(.gone)` ("This photo is no longer here"), not the upload's "Couldn't add your photo", and the screen
reads its person again when the sheet goes. The app names the person; Laurel notes on the report which photo that
person showed when it arrived and keys the report by it, so a new photo can be reported anew. Known limits: a photo
swapped while the sheet is up takes the report; the sheet on a profile pushed inside the Profile sheet is a sheet
over a sheet, like the group's and the tournament's report there (`design-and-ui.md`, known remainder).

**The viewer magnifies.** `PhotoViewerPage` over `PhotoZoom`: pinch about the fingers up to `viewerMaxZoom`, one
finger carries a magnified photo, double-tap puts it back (it does not magnify, as in the chat's viewer). The pages
do not turn while the shown photo is magnified, which a paged `TabView` cannot be made to do: `scrollDisabled` on it
changed nothing and a swipe over a magnified photo turned the page (seen on the first screenshots, and the reason
`testACoachsPhotosOpenFullScreenAndOneIsReported` failed), so the viewer's pages are a horizontal paging `ScrollView`
with `scrollPosition(id:)`. The review of the first version found, and the second fixes: the
carry was bounded by the page and not by the photo, so a wide photo could be carried off the screen (`Stage`, the
photo as fitted); a gesture that was cancelled dropped what the fingers had done (the drawn zoom is state and lands
from wherever a gesture ends); two fingers resting on a photo left it "magnified" at 1.02 and the pages held
(`viewerZoomRest`); one flag for all pages could stick after a page turn (a set by place).

**The library counts picks as they are tapped.** Found on the simulator's real library, never seen with the stand-in:
with more than one pick the system drew its own tick, and the bar's "Add" stayed empty until that tick was tapped, two
confirms in a row. The selection is now continuous and the library's own confirm is off (`PhotoLibraryPage`).

**Privacy.** The in-app policy and Laurel's page name photos: a "Photos." paragraph (stored to be shown, made smaller,
no place or camera data, shown also to people not signed in, anyone with the address can open one, a removed one
is deleted from storage while a copy can stay up to an hour in the delivery network and longer on other people's
devices, all deleted with the account), the residency paragraph names the delivery network as the second thing that
leaves the EU, and the moderation paragraph says a report keeps a copy of a message or a review only.
`PhotoPrivacyTests` pins that neither file of a prepared photo carries a place, a camera or a moment. Not changed, and
the owner's to decide: `PrivacyInfo.xcprivacy` declares no collected data at all (it did not before photos either), and
the App Store's privacy answers need "Photos" under user content.

**Checked on the simulator (iPhone, iOS 26.5).**
- The real system library, by a throwaway UI test tapping the picker's cells by their frames (the picker is another
  process: its cells are in the tree and not hittable): a 48-megapixel picture stored on its side with a place in its
  header, made for the purpose and added with `simctl addmedia`, and one of the simulator's own photographs went
  through pick, framing (upright), preparation, upload and set; three real pictures became a coach's three photos.
- A carry across rows: five tiles, the fifth carried to the first place, a quick swipe over a tile (nothing moves),
  the first carried to the fourth place; the order was read from each tile's average colour before and after.
- The UI test of the carry and of "Make it the cover" now proves the order by the tiles' colours
  (`averageColor(of:)`), so it fails when either is broken.
- The background live, not frozen: a frame a second for 48 seconds on Explore, Home and the Profile. The brightest
  bare background over that time ran from about (83, 21, 37) to (127, 25, 50), at the very top; small grey text
  would stand at 3.9:1 on the brightest of it and stands at 5.5:1 or better where it actually is (the e-mail line
  on the Profile); ink text at 10:1.
Screenshots: `groups-plan/avatars-photos-ideas/shots-2026-12-22/follow-up/`.

**Laurel's review, the app's side.** Laurel now deletes a photo from storage before it forgets it and answers
`TRY_AGAIN` while storage did not answer, so `ProfileStore.removePhoto()` repeats once like the set does (the coach's
removal already went through the gate that repeats). A suspended account's ticket and confirm are refused
(`ACCOUNT_SUSPENDED`, mapped already); the other new refusals reuse codes the app maps (`PHOTO_NOT_FOUND` for an
upload swapped before it was published, `PHOTO_NOT_ALLOWED` for a picture whose header declares more than the cap,
`PHOTOS_DISABLED` for a removal while photos are off). The changes are in the contract's section 3.4a.

**Gate for the staging commit.** `ci.sh lint` OK; build for testing with no warning in the app; the unit suite,
5,677 tests in 792 suites; `LilyProfileTests`, `LilyCoachesTests`, `LilyCoachSetupTests` and `LilyPremiumTests` in
full on the iPhone simulator, 53 tests; the viewer's walk and the two report walks on the iPad simulator as well;
`ci.sh release-build`. A last read of the rewritten viewer then found a pinch that joined a carry snapping back to
where the carry began, and three things that rest on how a scroll view behaves (stopping between two pages when
switched off, naming no page while laid out again, bouncing with one photo); after those fixes the build, the unit
suite and the seven photo UI tests were run again. Not run, by the staging rule: the full `ci.sh all`.

**Translations.** A review agent read the new keys in six languages against the catalog's own terms: no error of
meaning or grammar in Russian, Ukrainian, Polish, Spanish or French; Portuguese said "move to the start/end" for
"Move earlier/later" and mixed Brazilian forms into a European catalog; those and a dozen style points are corrected.
This is not a native speaker's read.

**Still open.** The camera (a simulator has none) and anything only a phone shows: the carry under a real finger,
the background at a display's real brightness, zoom against the pager's swipe on a device. A native read of the new
strings. A picture with a colour profile of some 60 KB or more (CMYK, a LUT profile) is refused by Laurel as no JPEG,
because the app keeps the picture's own colour space when it encodes and the frame header then lies beyond what
Laurel reads; the picker says "Couldn't read this photo". Converting to sRGB on the way out would lift it.

## 2026-12-25: the camera asks for leave first (review findings LF-06, LB2-04)

- **What was wrong.** Every way to the camera (the chat's "+", the profile photo's page, a coach's photos in the
  flow and on the profile) was offered when the device has a camera and opened `UIImagePickerController`
  whatever the person had answered the system; nothing read `AVCaptureDevice.authorizationStatus`. After a
  "Don't Allow", or under a restriction, the system draws a black viewfinder and says nothing.
- **One gate, in front of the one picker.** `CameraScreen` (`Core/Media/Views`) is what the chat's cover and
  `CameraPage` hold now, and the only place `CameraPicker` is made. It asks `CameraAccess` (`SystemCameraAccess`
  over AVFoundation, handed down by the root as `\.cameraAccess`) through `CameraGate`: allowed, the camera
  opens as before; never asked, the app puts the system's question itself (`requestAccess`) and the page is
  black until the answer, which then decides; refused or restricted, the page is a word ("No access to the
  camera" / "The camera is turned off for iskra in the system settings."), "Open Settings" and Cancel, as the
  Notifications page has them. The ways to the camera stay offered after a refusal: the button is how the
  person learns where to change it.
- **Not seen on a device.** A simulator has no camera, so every way to it is hidden there and no walk reaches
  the page; the refused page was drawn hosted (`fix/p6-y6b-shots/hosted-camera-refused-en.png` in the review
  folder). On a phone: refuse the camera at the first "Take a photo", tap it again, and the page with "Open
  Settings" must stand where the black viewfinder stood; allow it in Settings (the system restarts the app)
  and the camera opens.
- **Tests.** `CameraAccessTests`: the gate for the three standings, nobody asked twice, a restriction read as a
  refusal, the root's wiring.

## 2026-12-26: the library's read and the photo page's depth, each a small type with a suite (review finding LF-07)

Both rules were fixed as bugs on 2026-12-22 and lived in views, where no test reached them. The read of what the
library handed over is `PickReading.read(_:bytes:)` (`Core/Media/Services`): the pictures in the order picked,
how many picks gave no bytes, and nothing at all when the page's task was cancelled; `PhotoLibraryPage` calls it
and does with the answer what it did. Where the photo's page stands on the profile sheet's stack is
`PhotoPagePath` (`Features/Profile/Models`): a picture is framed only while the stack is deeper than it was
when the library or the camera was opened, and "use" or a failure takes off what stands over the photo's page.
`PickReadingTests` (4) and `PhotoPagePathTests` (3) pin them. One walk meets the system's library page itself,
without the stand-in pick (`LilyProfileTests+Library`): the page under its title on the sheet's own stack,
nothing framed, Back to the photo's page, the page again. What is picked inside the library is still walked by
nothing: it runs out of process. Written and compiled on this date, not run.

- **A refused address, and a true sentence (2026-12-26, the review's low bucket: LF-13, LF-12, LF-16, LF-17).**
  - Rows and snapshots go on naming a photo that was changed or removed; every appearance of every such row
    sent a request and wrote a warning. `CachedPhotoLoader` remembers an address its host answered 403, 404 or
    410 for and leaves it alone for ten minutes (`AppConfig.Media.refusedAddressPause`); a lost connection or a
    5xx is tried again at the next ask. In memory only: a new process asks once more.
  - "Never decodes the full bitmap" was not true: `workingSide` decodes the whole picture at the file's size
    when the frame keeps less than the photo's side (a tight crop at zoom 5). The comment and the contract now
    say so. Still open: capping the framing zoom by the picture's size, handing picks on one at a time, encoding
    the camera's shot off the main actor.
  - The cache's file checks read `URL.diskPath` (not percent-encoded), so a simulator under a Mac account with a
    space in its name gets cache hits. The attachment cache's twin line is chat's (done at the merge,
    2026-12-26).
  - Tests (written, not run): `PhotoCacheAndLoaderTests` (2 new), `LRUFilesTests` (new, 2).

- **The follow-up after the merge (2026-12-26, part 11; compiled, not run).** `DiskPhotoCache` and the chat's
  `DiskAttachmentCache` hold one `LRUFileStore` (`Core/System`) for the file work they shared (LF-17); nothing
  about either cache changed. A coach photo the backend refuses as no picture (`PHOTO_NOT_ALLOWED`) loses its
  tile, as one the device cannot read always did: another try could only upload the same two files (XB-10;
  `CoachPhotosModelTests.aPhotoTheBackendCallsNoPictureLeavesNoTileToTryAgain`). The cause, a colour profile
  past the 64 KiB Laurel reads, is still open above.
