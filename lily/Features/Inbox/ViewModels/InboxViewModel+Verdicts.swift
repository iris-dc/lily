import Foundation

/// What an invite's card says in place of its buttons.
extension InboxViewModel {
    /// The invite's answer or its lapse, as its dates say; and "Expired" for a pending invite whose accept the
    /// backend refused as no longer valid, which it may still list as pending until its date.
    func statusCaption(for item: InboxItem) -> String? {
        guard let invite = item.inviteAnswer else { return nil }
        if invite.status == .pending, store.isRefused(item.id) { return AppBranding.Inbox.expired }
        return invite.statusCaption(now: now())
    }
}
