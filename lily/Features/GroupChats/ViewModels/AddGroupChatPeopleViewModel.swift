import Foundation
import Observation

/// The add-people sheet of a group chat: the caller's candidates minus the chat's members, picked like a new chat's,
/// as many as the chat still has room for, and added in one write. The chat as the backend then has it goes to the
/// info screen behind the sheet, which writes Mine.
@Observable
final class AddGroupChatPeopleViewModel {
    /// What a read-back after a lost answer learns: the chat and who is in it.
    private struct Standing {
        let chat: SportGroup
        let roster: [GroupMember]
    }

    let picker: PeoplePicker
    private(set) var isSubmitting = false
    /// Set once the backend answered; the sheet dismisses when it appears.
    private(set) var updatedChat: SportGroup?

    private var chat: SportGroup
    private let repository: any GroupChatRepository
    private let groups: any GroupRepository
    private let logger: any Logging
    private let gate: WriteGate
    private let onChange: @MainActor (SportGroup) -> Void

    init(chat: SportGroup,
         repository: any GroupChatRepository,
         groups: any GroupRepository,
         errorCenter: ErrorCenter,
         logger: any Logging,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay,
         onChange: @escaping @MainActor (SportGroup) -> Void) {
        self.chat = chat
        self.repository = repository
        self.groups = groups
        self.logger = logger
        self.onChange = onChange
        picker = PeoplePicker(limit: Self.room(in: chat),
                              purpose: "group chat \(chat.id)",
                              errorCenter: errorCenter,
                              logger: logger) { try await repository.candidates(chatID: chat.id) }
        gate = WriteGate(category: .groups,
                         logger: logger,
                         tryAgainDelay: tryAgainDelay,
                         report: { errorCenter.report($0) },
                         isExpected: { $0 == .groupChatFull || $0 == .overtaken(.personOutOfReach) })
    }

    /// The picker never holds more than fits, so nothing here needs a hint.
    var issues: [GroupChatDraft.Issue] { [] }

    var canSubmit: Bool { !isSubmitting && updatedChat == nil && !picker.pickedIDs.isEmpty }

    func prepare() async {
        await picker.load()
    }

    /// Adds the picked people; a call while one is in flight is dropped. The gate repeats a `TRY_AGAIN` once and keeps
    /// a dismissed sheet quiet. A lost answer is read back before any popup: the backend commits before it answers,
    /// and people who are in the roster were added. A refusal that means the sheet is stale (the chat filled up, a
    /// person is gone) reaches the popup and the sheet catches up, so the next try can go.
    func submit() async {
        guard canSubmit else { return }
        isSubmitting = true
        defer { isSubmitting = false }
        let userIDs = picker.pickedIDs
        let what = "Adding \(userIDs.count) people to group chat \(chat.id)"
        var isStale = false
        await gate.run(what, settling: { await landed(what, userIDs, despite: $0) }, {
            do {
                finish(with: try await repository.add(userIDs: userIDs, to: chat.id))
                logger.info(.groups, "Group chat \(chat.id) took \(userIDs.count) more people (\(chat.memberCount) members)")
            } catch let error as AppError where error == .groupChatFull || error == .overtaken(.personOutOfReach) {
                isStale = true
                throw error
            }
        })
        if isStale { await catchUp() }
    }

    private func landed(_ what: String, _ userIDs: [String], despite error: any Error) async -> Bool {
        let readBack = LostAnswer<Standing>(category: .groups,
                                            logger: logger,
                                            leavesOutcomeUnknown: { $0 == .network || $0 == .groupChatUpdateFailed },
                                            refetch: { [self] in try await standing() },
                                            apply: { [self] in adopt($0.chat) })
        let settlement = await readBack.settle(what, despite: error) { standing in
            Set(standing.roster.map(\.userId)).isSuperset(of: userIDs)
        }
        if settlement.isLanded { updatedChat = chat }
        return settlement.isLanded
    }

    /// The roster before the room: read the other way round, an add that commits between the two reads would pair the
    /// old count with a roster that names the picks.
    private func standing() async throws -> Standing {
        let roster = try await groups.members(id: chat.id)
        return Standing(chat: try await groups.group(id: chat.id), roster: roster)
    }

    /// After a refusal that says the sheet is stale: the chat's room and the candidates as they are now. A failure
    /// here stays a warning; the refusal already reached the popup.
    private func catchUp() async {
        do {
            adopt(try await groups.group(id: chat.id))
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.warning(.groups, "Could not refresh group chat \(chat.id) after a refused add: \(error)")
        }
        await picker.load()
    }

    private func finish(with updated: SportGroup) {
        adopt(updated)
        updatedChat = updated
    }

    /// The chat as the backend has it: the picker takes what still fits and the screen behind follows.
    private func adopt(_ fresh: SportGroup) {
        chat = fresh
        picker.limit(to: Self.room(in: fresh))
        onChange(fresh)
    }

    private static func room(in chat: SportGroup) -> Int {
        max(0, chat.maxMembers - chat.memberCount)
    }
}

extension AddGroupChatPeopleViewModel: DraftSubmitting {
    var isDone: Bool { updatedChat != nil }
}
