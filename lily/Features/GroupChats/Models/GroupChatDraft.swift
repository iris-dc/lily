import Foundation

/// What a user fills in to start a group chat: its name and the people in it. Validated on device against the limits
/// the backend enforces (`AppConfig.Groups.nameLength` in UTF-16 units, `AppConfig.GroupChats.pickedRange`), so a
/// draft that passes never earns a 400 for them; the reserved names and the link rule stay the backend's.
nonisolated struct GroupChatDraft: Equatable, Sendable {
    /// Chosen once per draft and sent with every attempt: the backend uses it as the chat's id, so a create repeated
    /// after a lost answer finds its chat instead of making a second one. Lower-case, as the backend stores it.
    let clientId: String
    var name = ""
    /// The picked people, in the order they were picked; never the caller.
    var memberIDs: [String] = []

    init(clientId: String = UUID().uuidString.lowercased(), name: String = "", memberIDs: [String] = []) {
        self.clientId = clientId
        self.name = name
        self.memberIDs = memberIDs
    }

    /// One reason a draft cannot be sent, the name's first.
    enum Issue: CaseIterable, Hashable, Sendable {
        case nameTooShort
        case nameTooLong
        case tooFewPeople
        case tooManyPeople
    }

    var trimmedName: String { name.trimmed }

    /// What keeps the name alone from being sent; a rename judges only these.
    static func nameIssues(of name: String) -> [Issue] {
        let length = name.trimmed.wireLength
        let limits = AppConfig.Groups.nameLength
        if length < limits.lowerBound { return [.nameTooShort] }
        return length > limits.upperBound ? [.nameTooLong] : []
    }

    /// Everything that keeps the draft from being sent; empty means it can go.
    var issues: [Issue] {
        var issues = Self.nameIssues(of: name)
        let picked = AppConfig.GroupChats.pickedRange
        if memberIDs.count < picked.lowerBound { issues.append(.tooFewPeople) }
        if memberIDs.count > picked.upperBound { issues.append(.tooManyPeople) }
        return issues
    }

    var isValid: Bool { issues.isEmpty }
}
