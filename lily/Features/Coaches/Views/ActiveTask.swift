import SwiftUI

extension View {
    /// Runs `action` for `key` while the scene is active: as the view appears, again whenever `key` moves, and
    /// again each time the scene is active once more. Nothing runs for a scene that is not in front. What a run
    /// reads is its model's to decide: this only says when to ask.
    func taskWhileActive<Key: Hashable>(for key: Key, _ action: @escaping () async -> Void) -> some View {
        modifier(ActiveTask(key: key, action: action))
    }
}

private struct ActiveTask<Key: Hashable>: ViewModifier {
    let key: Key
    let action: () async -> Void
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        let isActive = scenePhase == .active
        return content.task(id: StartsOccasion(key: key, isActive: isActive)) {
            guard isActive else { return }
            await action()
        }
    }
}
