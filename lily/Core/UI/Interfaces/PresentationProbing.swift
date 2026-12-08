import Foundation

/// Whether something is presented over the app's root right now (a sheet, a cover, an alert), for whoever must not
/// present on top of it: the root can present only when nothing below it does.
protocol PresentationProbing {
    var isPresenting: Bool { get }
}
