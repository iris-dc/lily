import SwiftUI

/// The caller's message before the backend confirmed it: drawn as the stored bubble will be, the time under the last
/// of a run from the first frame, so the confirmation changes nothing a reader sees, or marked failed with the glyph,
/// the hint and a Retry / Delete menu (attached only then; an empty menu would still open on a long press). Its
/// attachments show from their files on the device. A tap on a failed bubble or its glyph retries, never one on the
/// row's empty space beside it; its quote finds the original like any bubble's. A failed bubble that can send nothing
/// again (its files left the device, or the backend would refuse it again) says so in its hint, a tap does nothing
/// and its menu is Delete alone. While its files go up again each shows the ring an upload shows in the strip, and
/// the menu offers Stop beside Delete. The time is the device's until the stored message brings the backend's, which
/// reads the same but across a minute's turn.
struct PendingMessageBubble: View {
    let message: PendingMessage
    let viewModel: ChatViewModel
    /// Whether no unsent message of the same run follows this one: only the last shows the time.
    var isLastInRun = true
    /// How much of the time line is still there (1 to 0) while the row arriving after this one takes the run over.
    var retiringTime: Double?
    let onTapQuote: (ReplyQuote) -> Void
    @Environment(\.motion) private var motion

    private typealias Copy = AppBranding.Chat

    var body: some View {
        let row = VStack(alignment: .trailing, spacing: 0) {
            bubble
            if message.hasFailed {
                Text(failedHint)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    // A hint of two lines ends each at the bubble's edge, as its one line does.
                    .multilineTextAlignment(.trailing)
                    .padding(.top, DesignTokens.Spacing.xs)
            } else {
                RunTimeLine(date: message.sentAt, isLastInRun: isLastInRun, retiringTime: retiringTime, side: .trailing)
            }
        }
        .bubbleRow(side: .trailing)
        .accessibilityIdentifier(AccessibilityIdentifiers.message(clientID: message.clientMessageID))
        if message.hasFailed {
            row.contextMenu { failedMenu }
        } else if message.isUploadingAgain {
            row.contextMenu { uploadingMenu }
        } else {
            row
        }
    }

    /// The failed glyph beside the content is the button that retries; a bubble on its way shows nothing beside it.
    private var bubble: some View {
        HStack(alignment: .center, spacing: DesignTokens.Spacing.sm) {
            if message.hasFailed {
                Image(systemName: DesignTokens.Symbols.failed)
                    .foregroundStyle(Color.lilyAccent)
                    .accessibilityLabel(failedHint)
            }
            if let poll = message.poll {
                PollBubble(poll: poll.preview, own: true, isEnabled: false)
                    .bubbleFill(own: true)
            } else {
                BubbleContent(text: message.text,
                              quote: message.replyTo,
                              isQuoteDeleted: message.replyTo.map(viewModel.quoteIsDeleted) ?? false,
                              own: true,
                              attachmentKinds: message.attachments.map(\.kind),
                              onTapQuote: onTapQuote) {
                    DraftGallery(drafts: message.shownAttachments, alignment: .trailing)
                }
            }
        }
        .contentShape(.rect)
        .onTapGesture {
            if message.canRetry { Task { await viewModel.retry(message) } }
        }
        .accessibilityAddTraits(message.canRetry ? .isButton : [])
    }

    private var failedHint: String { Copy.failedHint(for: message) }

    @ViewBuilder private var failedMenu: some View {
        if message.canRetry {
            Button(Copy.retry, systemImage: DesignTokens.Symbols.send) { Task { await viewModel.retry(message) } }
        }
        if !message.text.isEmpty {
            Button(Copy.copyMessage, systemImage: DesignTokens.Symbols.copy) { viewModel.copyWords(of: message) }
        }
        deleteButton
    }

    /// Stop ends the upload and leaves the bubble failed, to be sent again later or deleted.
    @ViewBuilder private var uploadingMenu: some View {
        Button(Copy.stopUpload, systemImage: DesignTokens.Symbols.stopUpload) { viewModel.stopUploadingAgain(message) }
        deleteButton
    }

    private var deleteButton: some View {
        Button(Copy.deleteMessage, systemImage: DesignTokens.Symbols.delete, role: .destructive) {
            // Animated, so the bubble's removal transition plays and the rows below close up; under Reduce Motion the
            // animation is nil and the row is cut.
            withAnimation(.messageArrival(motion)) { viewModel.discard(message) }
        }
    }
}
