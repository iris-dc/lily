import Foundation

/// Sending, retrying and deleting. A send shows its bubble at once and keeps its client id through every retry, so the
/// backend replays instead of duplicating; a `TRY_AGAIN` (the sender's own overlapping writes racing on the backend)
/// is repeated once by itself, an answer that never came is settled by a catch-up before Retry is offered, and a
/// send refused for uploads that are gone puts the bubble's files up again once (`+UploadAgain`).
extension ChatViewModel {
    func send() async {
        guard canSend else { return }
        let draft = outgoingDraft
        self.draft = MessageDraft()
        attachments.reset()
        pending.append(PendingMessage(draft: draft, sentAt: now()))
        await perform(draft)
    }

    /// Sends the bubble's draft again under the same client id. The bubble is looked up by that id rather than trusting
    /// the copy the tap carries, which may be stale: a quote dropped meanwhile must go out dropped, and a second tap
    /// landing before the first re-rendered finds the bubble `.sending` and sends nothing more. A bubble whose last
    /// send found its uploads gone puts its files up again first, since the ids it names can never be sent; one
    /// whose files left the device is not sent at all.
    func retry(_ message: PendingMessage) async {
        // A catch-up may have brought the message since the bubble failed: then there is nothing to send again.
        await retireLandedBubbles()
        guard !isCoolingDown, let current = pendingMessage(message.clientMessageID), current.canRetry else { return }
        updatePending(current.clientMessageID) { $0.state = .sending }
        if current.needsUpload {
            await uploadAgainAndSend(current.clientMessageID)
        } else {
            await perform(current.draft)
        }
    }

    /// Drops the bubble for good: its files leave the device with it (a failed bubble keeps them for Retry until
    /// then), an upload made again for it stopped first.
    func discard(_ message: PendingMessage) {
        outbox.stop(message.clientMessageID)
        pending.removeAll { $0.id == message.id }
        message.deleteLocalFiles()
    }

    /// The tombstone shows at once, as the bubble's menu closes: landing with the answer, it moved the rows above it
    /// while the keyboard was returning. A failure brings the message back, unless the backend has no such message;
    /// an unknown outcome too, since Delete can be tapped again and an already deleted message keeps the tombstone.
    /// Once the backend answered, or said the message was gone already, what it said leaves the quotes of it held
    /// here and its pin.
    func delete(_ message: ChatMessage) async {
        mutateRoom { $0.markDeleted(id: message.id) }
        do {
            _ = try await repository.delete(groupID: group.id, messageID: message.id)
            mutateRoom { $0.applyDeleted(id: message.id) }
            logger.info(.chat, "Message \(message.id) deleted in group \(group.id)")
        } catch {
            if error as? AppError == .messageNotFound {
                mutateRoom { $0.applyDeleted(id: message.id) }
            } else {
                mutateRoom { $0.restore(message) }
            }
            report(error, during: "Deleting a message")
        }
    }

    /// The bubble of `clientMessageID` as the outbox holds it now; `nil` once it was replaced or discarded, or the
    /// session ended.
    func pendingMessage(_ clientMessageID: String) -> PendingMessage? {
        pending.first { $0.clientMessageID == clientMessageID }
    }

    /// Changes the bubble of `clientMessageID` in place; a bubble already replaced or discarded is left alone.
    func updatePending(_ clientMessageID: String, _ change: (inout PendingMessage) -> Void) {
        guard let index = pending.firstIndex(where: { $0.clientMessageID == clientMessageID }) else { return }
        change(&pending[index])
    }

    /// `mayUploadAgain` is true for the send a tap starts and false for the one that follows an upload made again,
    /// so one tap uploads the files again once at most. The send is the outbox's to stop: a cleared chat, a room
    /// the caller is out of and the session's end drop the bubble and end the send with it, a wait before its
    /// repeat included.
    func perform(_ draft: MessageDraft, mayUploadAgain: Bool = true) async {
        let sender = identity.currentUserID
        do {
            let sent = try await outbox.run(for: draft.clientMessageID) { [self] in
                try await sendRepeatingOnce(draft, from: sender)
            }
            await settle(draft.clientMessageID, with: sent.message)
            logger.info(.chat, "Message sent \(sent.message.id) in group \(group.id)")
            if sent.movedReadMarker { readMarker.sendMovedMarker(to: sent.message.id) }
            await readMarker.ownMessageStored(sent.message.id, onScreen: isOnScreen)
            await adoptEpoch(sent.channelEpoch)
        } catch AppError.attachmentNotFound where mayUploadAgain {
            logger.warning(.chat, "Send \(draft.clientMessageID) in group \(group.id) names uploads that are gone")
            await uploadAgainAndSend(draft.clientMessageID)
        } catch {
            await handleSendFailure(error, clientMessageID: draft.clientMessageID)
        }
    }

    /// The send and the one repeat every write makes (`LostRace`), its wait on the injected sleep. Each request
    /// looks for the bubble first, since up to fifteen seconds may lie behind it.
    private func sendRepeatingOnce(_ draft: MessageDraft, from sender: String?) async throws -> SentMessage {
        try await LostRace.attemptTwice(delay: tryAgainDelay,
                                        sleep: sleep,
                                        logger: logger,
                                        category: .chat,
                                        retrying: "Send in group \(group.id)") {
            guard isStillWanted(draft.clientMessageID, from: sender) else { throw CancellationError() }
            return try await repository.send(groupID: group.id, draft)
        }
    }

    /// Whether a request may still go out for the bubble: it is still in the outbox (a cleared chat, a room that
    /// was removed and the session's end take it), this screen's room is still the caller's, and the caller is who
    /// started the send.
    private func isStillWanted(_ clientMessageID: String, from sender: String?) -> Bool {
        pendingMessage(clientMessageID) != nil && !isGone && identity.currentUserID == sender
    }

    /// The stored message replaces the bubble (the live echo arriving first has already done so). The bubble's files are
    /// seeded before the message goes in, or its thumbnail request would download what was just sent; `mutateRoom`
    /// re-reads the room after the await, so a room dropped meanwhile is not re-created.
    private func settle(_ clientMessageID: String, with message: ChatMessage) async {
        await confirmPending(clientMessageID: clientMessageID, with: message)
        mutateRoom { $0.insert(message) }
    }

    private func handleSendFailure(_ error: any Error, clientMessageID: String) async {
        guard !AppError.isCancellation(error) else {
            markFailed(clientMessageID)
            return
        }
        if let appError = error as? AppError, appError.leavesSendOutcomeUnknown, await landed(clientMessageID) {
            logger.info(.chat, "Send landed for \(clientMessageID) in group \(group.id) despite \(appError)")
            return
        }
        markFailed(clientMessageID)
        switch error as? AppError {
        case .rateLimited(let retryAfter):
            cooldownUntil = now().addingTimeInterval(retryAfter ?? AppConfig.Chat.rateLimitCooldownFallback)
        case .replyTargetNotFound:
            dropReply(from: clientMessageID)
        case .attachmentNotFound:
            // The refusal does not say which upload is missing, so the next tap starts from the files.
            updatePending(clientMessageID) { $0.fail(losing: .uploads) }
        case .some(let refusal):
            // What no repeat of the same message changes leaves the bubble Delete alone.
            updatePending(clientMessageID) { $0.fail(for: PendingMessage.DeadEnd(refusal)) }
        case nil:
            break
        }
        report(error, during: "Send")
    }

    /// The backend commits before it answers: after a lost answer the catch-up may already show the message, which
    /// then replaces the bubble like an answer would.
    private func landed(_ clientMessageID: String) async -> Bool {
        logger.warning(.chat, "Send outcome unknown for \(clientMessageID) in group \(group.id); catching up")
        do {
            try await catchUp.catchUp(groupID: group.id)
        } catch {
            logger.warning(.chat, "Catch-up after an unknown send outcome failed in group \(group.id): \(error)")
        }
        guard let message = room.message(clientMessageID: clientMessageID) else { return false }
        await confirmPending(clientMessageID: clientMessageID, with: message)
        await readMarker.ownMessageStored(message.id, onScreen: isOnScreen)
        return true
    }

    private func markFailed(_ clientMessageID: String) {
        updatePending(clientMessageID) { $0.fail() }
    }
}
