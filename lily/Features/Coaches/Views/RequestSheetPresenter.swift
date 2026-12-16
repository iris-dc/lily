import SwiftUI

extension View {
    /// Presents what stands on `host` as a sheet, from above whatever this view holds.
    func requestSheet<Standing: RequestSheetStanding>(of host: RequestSheetHost<Standing>,
                                                      @ViewBuilder content: @escaping (Standing) -> some View) -> some View {
        modifier(RequestSheetPresenter(host: host, sheet: content))
    }
}

/// The sheet of what stands on a host. The system clears a sheet's item when it takes the sheet down; the host
/// is told, and decides the rest. A modifier of its own, so what the host raises and lowers runs this body and
/// not the body of the view the sheet hangs from: the Coaches tab, whose body run again would have its stack
/// compared and laid out anew in the very update that raises a sheet or takes one down.
private struct RequestSheetPresenter<Standing: RequestSheetStanding, Sheet: View>: ViewModifier {
    let host: RequestSheetHost<Standing>
    let sheet: (Standing) -> Sheet

    func body(content: Content) -> some View {
        content.sheet(item: Binding(get: { host.presented }, set: { if $0 == nil { host.dismissed() } }),
                      onDismiss: host.sheetGone,
                      content: sheet)
    }
}
