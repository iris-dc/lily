import Foundation
import Observation

/// The rename sheet of a group chat: the name as a draft, saved once it is valid and differs, then handed to the info
/// screen behind the sheet, which writes Mine.
@Observable
final class RenameGroupChatViewModel {
    var name: String
    private(set) var isSubmitting = false
    /// Set once the backend answered; the sheet dismisses when it appears.
    private(set) var renamedChat: SportGroup?

    private let chat: SportGroup
    private let repository: any GroupChatRepository
    private let logger: any Logging
    private let gate: WriteGate
    private let onChange: @MainActor (SportGroup) -> Void

    init(chat: SportGroup,
         repository: any GroupChatRepository,
         errorCenter: ErrorCenter,
         logger: any Logging,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay,
         onChange: @escaping @MainActor (SportGroup) -> Void) {
        self.chat = chat
        name = chat.name
        self.repository = repository
        self.logger = logger
        self.onChange = onChange
        gate = WriteGate(category: .groups, logger: logger, tryAgainDelay: tryAgainDelay, report: { errorCenter.report($0) })
    }

    var issues: [GroupChatDraft.Issue] { GroupChatDraft.nameIssues(of: name) }

    /// Nothing to save until the name differs from the chat's.
    var hasChanges: Bool { name.trimmed != chat.name }

    var canSubmit: Bool { !isSubmitting && renamedChat == nil && hasChanges && issues.isEmpty }

    /// Saves the name; a call while one is in flight is dropped. Repeating a rename is harmless, so there is no
    /// outcome to second-guess.
    func submit() async {
        guard canSubmit else { return }
        isSubmitting = true
        defer { isSubmitting = false }
        let name = name.trimmed
        await gate.run("Rename of group chat \(chat.id)") {
            let renamed = try await repository.rename(id: chat.id, to: name)
            renamedChat = renamed
            onChange(renamed)
            logger.info(.groups, "Group chat \(renamed.id) renamed")
        }
    }
}

extension RenameGroupChatViewModel: DraftSubmitting {
    var isDone: Bool { renamedChat != nil }
}
