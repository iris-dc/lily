import Foundation
import Observation

/// Owns the draft of a new group chat (its name here, its people in the picker) and sends it once. It decides when
/// the draft may go, keeps a second tap from sending it twice, and hands the created chat to Mine and the sheet's
/// caller, who opens it.
@Observable
final class NewGroupChatViewModel {
    /// What the line under the name says: what is still missing, the name's fault first, then how the picking stands.
    enum Status: Equatable {
        /// The name as typed cannot go.
        case nameIssue(GroupChatDraft.Issue)
        case needsPeople
        case needsName
        /// As many people as a chat takes are picked, which is why the other rows take no tap.
        case full
        case picked(Int)
    }

    var name = ""
    let picker: PeoplePicker
    private(set) var isSubmitting = false
    /// Set once the backend answered; the sheet dismisses when it appears.
    private(set) var createdChat: SportGroup?

    /// Sent with every attempt, so a repeat after a lost answer finds the chat instead of making a second one.
    private let clientID: String
    private let repository: any GroupChatRepository
    private let groups: any GroupRepository
    private let identity: any IdentityProvider
    private let store: MyGroupsStore
    private let logger: any Logging
    /// The chat is ours when the caller owns what the backend holds under the draft's id.
    private let flow: CreateFlow<SportGroup>
    private let gate: WriteGate
    /// Told of a chat the create itself answered, before it opens: nothing has been said in it yet.
    private let startRoom: @MainActor (SportGroup) -> Void
    private let onCreated: @MainActor (SportGroup) -> Void
    /// The attempts whose outcome stayed unknown. Any of them may have landed, so a chat found under the id may carry
    /// one's name and people instead of the draft's.
    private var unsettled: [Asked] = []
    /// The last create named someone the backend does not know; the picker is read again.
    private var namesUnknownPerson = false

    init(repository: any GroupChatRepository,
         groups: any GroupRepository,
         identity: any IdentityProvider,
         store: MyGroupsStore,
         errorCenter: ErrorCenter,
         logger: any Logging,
         clientID: String = UUID().uuidString.lowercased(),
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay,
         startRoom: @escaping @MainActor (SportGroup) -> Void = { _ in },
         onCreated: @escaping @MainActor (SportGroup) -> Void) {
        self.clientID = clientID
        self.repository = repository
        self.groups = groups
        self.identity = identity
        self.store = store
        self.logger = logger
        self.startRoom = startRoom
        self.onCreated = onCreated
        picker = PeoplePicker(limit: AppConfig.GroupChats.pickedRange.upperBound,
                              purpose: "a new group chat",
                              errorCenter: errorCenter,
                              logger: logger) { try await repository.candidates(chatID: nil) }
        flow = CreateFlow(noun: "group chat",
                          category: .groups,
                          logger: logger,
                          tryAgainDelay: tryAgainDelay,
                          report: { errorCenter.report($0) },
                          isExpected: { $0 == .groupChatLimit || $0 == .overtaken(.personOutOfReach) },
                          leavesOutcomeUnknown: Self.leavesOutcomeUnknown,
                          notFound: .groupNotFound,
                          lookup: { try await groups.group(id: $0) },
                          isOurs: { $0.isGroupChat && $0.role == .owner })
        gate = WriteGate(category: .groups,
                         logger: logger,
                         tryAgainDelay: tryAgainDelay,
                         report: { errorCenter.report($0) },
                         isExpected: { $0 == .groupChatFull || $0 == .overtaken(.personOutOfReach) })
    }

    var draft: GroupChatDraft {
        GroupChatDraft(clientId: clientID, name: name, memberIDs: picker.pickedIDs)
    }

    var issues: [GroupChatDraft.Issue] { draft.issues }

    var canSubmit: Bool { !isSubmitting && createdChat == nil && draft.isValid }

    var status: Status {
        let hasName = !name.trimmed.isEmpty
        if hasName, let issue = GroupChatDraft.nameIssues(of: name).first { return .nameIssue(issue) }
        if picker.pickedIDs.count < AppConfig.GroupChats.pickedRange.lowerBound { return .needsPeople }
        if !hasName { return .needsName }
        return picker.isFull ? .full : .picked(picker.pickedIDs.count)
    }

    func prepare() async {
        await picker.load()
    }

    /// Sends the draft. A call while one is in flight is dropped; a dismissed sheet (cancellation) stays quiet; a
    /// failure goes to the popup unless the backend turns out to have the chat already (`CreateFlow`). An answer for a
    /// caller who signed out or changed meanwhile is dropped: nothing enters Mine, nothing opens.
    func submit() async {
        guard canSubmit else { return }
        isSubmitting = true
        defer { isSubmitting = false }
        let chat = await chat(for: draft, sentBy: identity.currentUserID)
        await reloadPeopleIfUnknown()
        guard let chat else { return }
        createdChat = chat
        store.add(chat)
        onCreated(chat)
    }

    /// The chat the backend holds for the draft. One the create itself answered was made from this draft, and its
    /// room starts empty (`startRoom`) when no earlier attempt may have made it, so it opens without waiting for a
    /// first page. One found another way (a reused id, or the lookup after an unknown outcome) may be an earlier
    /// attempt's, with another name and other people: it is brought in line with the draft before it opens.
    private func chat(for draft: GroupChatDraft, sentBy caller: String?) async -> SportGroup? {
        var origin = Origin.found
        let created = await flow.submit(clientID: draft.clientId,
                                        describing: { "(\($0.memberCount) members)" },
                                        send: {
                                            let chat = try await create(draft)
                                            origin = .answered
                                            return chat
                                        },
                                        update: {
                                            origin = .reused
                                            return try await groups.group(id: draft.clientId)
                                        })
        guard let created else { return nil }
        if let caller, !identity.isStillCaller(caller, orDrop: "Group chat create answer", logger: logger) { return nil }
        guard origin != .answered else {
            // After an attempt whose outcome stayed unknown the answer may be that attempt's chat replayed, which
            // somebody may have written in since.
            if unsettled.isEmpty { startRoom(created) }
            return created
        }
        let asked = Asked(draft)
        guard origin == .reused || unsettled.contains(where: { $0 != asked }) else { return created }
        return await aligned(created, with: draft)
    }

    private func create(_ draft: GroupChatDraft) async throws -> SportGroup {
        do {
            return try await repository.create(draft)
        } catch let error as AppError {
            if error == .overtaken(.personOutOfReach) { namesUnknownPerson = true }
            if Self.leavesOutcomeUnknown(error), !unsettled.contains(Asked(draft)) { unsettled.append(Asked(draft)) }
            throw error
        }
    }

    private func add(_ userIDs: [String], to chatID: String) async throws -> SportGroup {
        do {
            return try await repository.add(userIDs: userIDs, to: chatID)
        } catch AppError.overtaken(.personOutOfReach) {
            namesUnknownPerson = true
            throw AppError.overtaken(.personOutOfReach)
        }
    }

    /// A `.network` or `.groupChatCreationFailed` (which also covers an id someone else owns) may have landed.
    nonisolated private static func leavesOutcomeUnknown(_ error: AppError) -> Bool {
        error == .network || error == .groupChatCreationFailed
    }

    /// A pick the backend refused as unknown is let go by a fresh list, when that list no longer names them.
    private func reloadPeopleIfUnknown() async {
        guard namesUnknownPerson else { return }
        namesUnknownPerson = false
        await picker.load()
    }

    /// The stored chat as the draft describes it: the name is set, whoever an earlier attempt picked and the draft no
    /// longer names is removed, then whoever is missing is added (the creator may do all three). People somebody else
    /// put in stay. `nil` after a failure, which reached the popup; the chat exists all the same, so Mine lists it as
    /// it stands, and the next submit aligns again.
    private func aligned(_ created: SportGroup, with draft: GroupChatDraft) async -> SportGroup? {
        let id = created.id
        var chat = created
        let unpicked = unsettled.reduce(into: Set<String>()) { $0.formUnion($1.people) }.subtracting(draft.memberIDs)
        let landed = await gate.run("Aligning group chat \(id) with its draft") {
            if chat.name != draft.trimmedName {
                chat = try await repository.rename(id: id, to: draft.trimmedName)
            }
            let roster = try await groups.members(id: id)
            // Out before in, so a draft that swaps many people still fits the chat.
            for member in roster where member.role != .owner && unpicked.contains(member.userId) {
                chat = try await groups.remove(id: id, userID: member.userId)
            }
            let present = Set(roster.map(\.userId))
            let missing = draft.memberIDs.filter { !present.contains($0) }
            if !missing.isEmpty {
                chat = try await add(missing, to: id)
            }
            logger.info(.groups, "Group chat \(id) brought in line with its draft (\(chat.memberCount) members)")
        }
        guard landed else {
            store.add(chat)
            return nil
        }
        return chat
    }
}

/// How the chat in hand was come by: answered by the create, read back under a reused id, or found by the lookup.
private enum Origin {
    case answered, reused, found
}

/// What an attempt asked for, as the backend compares it: the stripped name and the set of people.
private struct Asked: Equatable {
    let name: String
    let people: Set<String>

    init(_ draft: GroupChatDraft) {
        name = draft.trimmedName
        people = Set(draft.memberIDs)
    }
}

extension NewGroupChatViewModel: DraftSubmitting {
    var isDone: Bool { createdChat != nil }
}
