import Foundation

/// Where "Get a pack" stands: above the coach's page it is asked on, so the sheet outlives that page once the
/// request went through and the caller is led on under it.
protocol PackSheetRaising: AnyObject {
    /// `request` went through: its sheet says so with `pack`, and the caller is led on from there. With that
    /// sheet down, they are led on at once, unless it had yielded to a screen they asked for.
    func say(_ pack: SessionPack, of request: PackRequestViewModel)
    /// `request` came to nothing (it was refused): a sheet that yielded while it was out waits for no answer
    /// of it.
    func cameToNothing(_ request: PackRequestViewModel)
}
