import SwiftUI

extension View {
    /// The centred question before a write that cannot be taken back, asked while `item` holds what it is about:
    /// the destructive answer runs `confirm` on it, the other leaves things as they are and writes nothing.
    /// One shape for every such question of the feature, over its words.
    func asks<Item, Words: QuestionWording>(
        _ item: Binding<Item?>,
        in words: @escaping (Item) -> Words,
        confirm: @escaping (Item) async -> Void
    ) -> some View {
        alert(item: item,
              title: { words($0).title },
              actions: { asked in
                  Button(words(asked).confirmTitle, role: .destructive) {
                      Task { await confirm(asked) }
                  }
                  Button(words(asked).keepTitle, role: .cancel) {}
              },
              message: { Text(words($0).message) })
    }
}
