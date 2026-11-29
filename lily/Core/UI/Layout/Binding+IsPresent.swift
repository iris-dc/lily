import SwiftUI

extension Binding {
    /// True while the optional holds a value; set false it clears the value, set true it changes nothing (an alert is
    /// only ever dismissed through it). What `alert(presenting:)` needs, since SwiftUI has no `item:` form of it.
    func isPresent<Wrapped>() -> Binding<Bool> where Value == Wrapped? {
        Binding<Bool>(get: { wrappedValue != nil }, set: { if !$0 { wrappedValue = nil } })
    }
}

extension View {
    /// An alert driven by an optional item, like `sheet(item:)`: shown in the middle of the screen while `item` holds a
    /// value, titled from it, its buttons and message built from it, and the item cleared when it is dismissed. Every
    /// destructive confirmation asks through this one centered shape.
    func alert<Item, Actions: View, Message: View>(
        item: Binding<Item?>,
        title: (Item) -> String,
        @ViewBuilder actions: @escaping (Item) -> Actions,
        @ViewBuilder message: @escaping (Item) -> Message
    ) -> some View {
        // On a zero-size host wearing ink: the alert takes the tint of the view it is attached to, and the accent
        // would paint a plain action (Cancel, Start) as red as a destructive one.
        background(
            Color.clear
                .alert(item.wrappedValue.map(title) ?? "",
                       isPresented: item.isPresent(),
                       presenting: item.wrappedValue,
                       actions: actions,
                       message: message)
                .tint(Color.lilyInk)
        )
    }
}
