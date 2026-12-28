import Foundation

nonisolated extension AppBranding {
    /// Copy of a profile photo and of a coach's photos: the page a photo is set on, the library and the framing
    /// pages, the page a coach manages theirs on, and the photo opened full screen.
    enum Photos {
        static var title: String { AppBranding.Chat.Attachments.photo }
        static var chooseFromLibrary: String { localized("Choose from library") }
        static var takePhoto: String { localized("Take a photo") }
        /// Where the camera would be, once the system permission was declined: the only way back is the settings.
        static var cameraRefusedTitle: String { localized("No access to the camera") }
        static var cameraRefusedMessage: String { localized("The camera is turned off for iskra in the system settings.") }
        static var remove: String { localized("Remove photo") }
        static var cropTitle: String { localized("Move and pinch") }
        static var usePhoto: String { localized("Use photo") }
        static var libraryTitle: String { localized("Library") }
        static var uploading: String { localized("Uploading photo") }
        /// VoiceOver's name for the profile's circle, which opens the photo's page.
        static var changeYours: String { localized("Change your photo") }
        static var addYours: String { localized("Add a photo") }
        static var removeDialogTitle: String { localized("Remove your photo?") }

        /// The library's bar button once pictures are selected.
        static func add(_ count: Int) -> String {
            count == 0 ? localized("Add") : localized("Add \(count)")
        }

        /// A coach's photos.
        static var coachTitle: String { localized("Photos") }
        static var coachRowEmpty: String { localized("Show how you coach") }
        static var coachStepTitle: String { coachRowEmpty }
        static var reorderHint: String { localized("Hold and drag to change the order. The first photo is your cover.") }
        static var cover: String { localized("Cover") }
        static var makeCover: String { localized("Make it the cover") }
        static var removeOne: String { remove }
        /// VoiceOver's actions on one of a coach's photos: the order, without carrying a tile.
        static var moveEarlier: String { localized("Move earlier") }
        static var moveLater: String { localized("Move later") }
        static var tryAgain: String { AppBranding.Groups.tryAgain }
        static var report: String { localized("Report photo") }
        static var addOne: String { localized("Add photos") }
        /// VoiceOver's name for the menu of a photo opened full screen.
        static var more: String { localized("More") }

        /// How many places are taken, as "6 of 10".
        static func count(_ held: Int, of limit: Int) -> String { localized("\(held) of \(limit)") }
        static func coachStepCaption(limit: Int) -> String { localized("Up to \(limit) photos. You can add them later.") }
        /// VoiceOver's name for one of a coach's photos, by its place.
        static func photoNumber(_ place: Int, of total: Int) -> String { localized("Photo \(place) of \(total)") }
    }
}
