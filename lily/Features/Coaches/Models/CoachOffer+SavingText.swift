import Foundation

nonisolated extension CoachOffer {
    /// "10%" in the app's language: the whole percent a pack saves (`saving(with:)`), as the user's locale writes
    /// one. The one wording of it, for the coach's own lines and the ones a player reads.
    static func savingText(percent: Int) -> String {
        percent.formatted(.percent.locale(AppLocale.locale))
    }

    /// "save 10%": what a pack saves, as the short note after its price on either side's screens.
    static func savingNote(percent: Int) -> String {
        AppBranding.Coaches.PlayerPacks.saving(savingText(percent: percent))
    }
}
