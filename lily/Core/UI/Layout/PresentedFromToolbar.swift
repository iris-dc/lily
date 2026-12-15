import SwiftUI

extension View {
    /// Goes on what a toolbar's button presents (a sheet, a dropdown panel). A bar draws its glyphs a size up and
    /// hands that size to whatever is presented from inside it, where every glyph would come out larger than on
    /// the same screen raised from a page.
    func presentedFromToolbar() -> some View {
        environment(\.imageScale, .medium)
    }
}
