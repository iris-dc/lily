import SwiftUI

/// One member's message as a bubble: the caller's in the accent, trailing; everyone else's on the surface, leading,
/// with the sender's avatar and name on the first bubble of a run (both open `profile`; a deleted sender shows the
/// tombstone's glyph and localized name and opens nothing) and the time under the last.
/// A quote sits above the words, pictures and videos as a gallery (the bubble itself when there is nothing else), files
/// as cards; taps go up through `onTapQuote`, `onTapAttachment` and `onOpenFile`. Plain fills, never glass: a chat
/// scrolls dozens of these at once. An accessibility container, so what is inside keeps its own identifier.
struct MessageBubble: View {
    let row: MessageRow
    let profile: UserProfileDestination
    let loader: AttachmentLoader
    /// Whether this device knows the quoted original is gone (`ChatViewModel.quoteIsDeleted`).
    var isQuoteDeleted = false
    /// How much of the time line is still there (1 to 0) while the row arriving after this one takes the run over;
    /// `nil` when nothing is leaving.
    var retiringTime: Double?
    var onTapQuote: (ReplyQuote) -> Void = { _ in }
    var onTapAttachment: (AttachmentSelection) -> Void = { _ in }
    var onOpenFile: (URL) -> Void = { _ in }
    var onFileFailure: (any Error) -> Void = { _ in }
    /// A poll's vote (`[]` never comes from here: a vote is taken back from the long press) and View votes.
    var onVote: ([String]) -> Void = { _ in }
    var onShowVoters: () -> Void = {}

    var body: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.sm) {
            if !row.isOwn { avatarColumn }
            VStack(alignment: side.horizontal, spacing: 0) {
                if row.isFirstInRun, !row.isOwn { senderName.padding(.bottom, DesignTokens.Spacing.xs) }
                bubble
                RunTimeLine(date: row.message.sentAt, isLastInRun: row.isLastInRun, retiringTime: retiringTime, side: side)
            }
        }
        .bubbleRow(side: side)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
    }

    private var side: Alignment { row.isOwn ? .trailing : .leading }

    /// The sender's account was deleted: the fixed glyph stands in the avatar's circle, the localized name replaces
    /// the stored placeholder, and neither opens a profile (`Tombstone`).
    private var senderDeleted: Bool { row.message.deleted == true }

    /// Only the first bubble of a run shows the avatar; the rest keep its column so the run lines up. The name link
    /// speaks for both, so the avatar's stays out of the accessibility tree.
    @ViewBuilder private var avatarColumn: some View {
        if row.isFirstInRun {
            avatar.accessibilityHidden(true)
        } else {
            Color.clear.frame(width: DesignTokens.Layout.avatarSmall, height: 0)
        }
    }

    @ViewBuilder private var avatar: some View {
        if senderDeleted {
            AvatarCircle(systemImage: Tombstone.symbol, size: DesignTokens.Layout.avatarSmall, tint: .secondary)
        } else {
            profileLink {
                AvatarCircle(initials: row.senderName.initials,
                             size: DesignTokens.Layout.avatarSmall,
                             tint: .secondary,
                             photo: row.senderPhoto)
            }
        }
    }

    @ViewBuilder private var senderName: some View {
        if senderDeleted {
            senderNameText
        } else {
            profileLink { senderNameText }
        }
    }

    private var senderNameText: some View {
        Text(Tombstone.displayName(row.senderName, deleted: row.message.deleted))
            .font(LilyTheme.Fonts.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
    }

    private func profileLink(@ViewBuilder _ label: () -> some View) -> some View {
        NavigationLink(value: profile) {
            label()
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var bubble: some View {
        if row.message.isDeleted {
            Text(AppBranding.Chat.deletedPlaceholder)
                .italic()
                .foregroundStyle(BubbleInk(own: row.isOwn).secondary)
                .bubbleFill(own: row.isOwn)
        } else if let poll = row.message.poll {
            PollBubble(poll: poll, own: row.isOwn, onVote: onVote, onShowVoters: onShowVoters)
                .bubbleFill(own: row.isOwn)
        } else {
            BubbleContent(text: row.message.text ?? "",
                          quote: row.message.replyTo,
                          isQuoteDeleted: isQuoteDeleted,
                          own: row.isOwn,
                          attachmentKinds: row.message.attachments.map(\.kind),
                          onTapQuote: onTapQuote) {
                AttachmentGallery(message: row.message,
                                  loader: loader,
                                  own: row.isOwn,
                                  alignment: side,
                                  onTap: onTapAttachment,
                                  onOpenFile: onOpenFile,
                                  onFileFailure: onFileFailure)
            }
        }
    }

    /// Named as the row is identified: the caller's own by its client id, which keeps a bubble's name across the
    /// optimistic-to-stored swap, anybody else's by the server id, since two senders may use one client id.
    private var identifier: String {
        guard row.isOwn, let clientID = row.message.clientMessageId else {
            return AccessibilityIdentifiers.message(id: row.message.id)
        }
        return AccessibilityIdentifiers.message(clientID: clientID)
    }
}

#if DEBUG
#Preview {
    let now = Date.now
    let other = ChatMessage(id: "1",
                            groupId: "g",
                            senderUserId: "u-2",
                            senderName: "Marta",
                            text: "Anyone up for a game this week? The pitch by the canal is free on Thursday.",
                            sentAt: now)
    let own = ChatMessage(id: "2", groupId: "g", senderUserId: "me", senderName: "You", text: "Thursday works.", sentAt: now)
    let deleted = ChatMessage(id: "3", groupId: "g", senderUserId: "u-2", senderName: "Marta", sentAt: now, isDeleted: true)
    let reply = ChatMessage(id: "4",
                            groupId: "g",
                            senderUserId: "u-2",
                            senderName: "Marta",
                            text: "Great, see you there.",
                            sentAt: now,
                            replyTo: ReplyQuote(quoting: own, senderName: "You"))
    let loader = AppDependencies.makeMock().groups.attachments.loader
    ContentScreen {
        VStack(spacing: DesignTokens.Spacing.xs) {
            bubble(other, isOwn: false, isFirstInRun: true, isLastInRun: false, loader: loader)
            bubble(deleted, isOwn: false, isFirstInRun: false, isLastInRun: true, loader: loader)
            bubble(own, isOwn: true, isFirstInRun: true, isLastInRun: true, loader: loader)
            bubble(reply, isOwn: false, isFirstInRun: true, isLastInRun: true, loader: loader)
        }
        .padding()
    }
}
#endif

private func bubble(_ message: ChatMessage,
                    isOwn: Bool,
                    isFirstInRun: Bool,
                    isLastInRun: Bool,
                    loader: AttachmentLoader) -> MessageBubble {
    MessageBubble(row: MessageRow(message: message,
                                  isOwn: isOwn,
                                  senderName: message.senderName,
                                  isFirstInRun: isFirstInRun,
                                  isLastInRun: isLastInRun),
                  profile: UserProfileDestination(userId: message.senderUserId, displayName: message.senderName),
                  loader: loader)
}
