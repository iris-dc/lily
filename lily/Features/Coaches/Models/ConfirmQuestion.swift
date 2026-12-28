import Foundation

/// The words of a question asked before a write that cannot be taken back: what is asked, what a yes means, and
/// the two answers. Every such question of the feature is asked in one shape over these four (`View.asks`).
nonisolated protocol QuestionWording {
    var title: String { get }
    var message: String { get }
    /// The answer that writes.
    var confirmTitle: String { get }
    /// The answer that leaves things as they are.
    var keepTitle: String { get }
}

/// A question's words by themselves, where no type of its own words it.
nonisolated struct ConfirmQuestion: QuestionWording, Equatable, Sendable {
    let title: String
    let message: String
    let confirmTitle: String
    let keepTitle: String
}

nonisolated extension ConfirmQuestion {
    init(_ words: some QuestionWording) {
        self.init(title: words.title, message: words.message, confirmTitle: words.confirmTitle, keepTitle: words.keepTitle)
    }
}

nonisolated extension SessionCancelQuestion: QuestionWording {}
nonisolated extension PackQuestion: QuestionWording {}

nonisolated extension SessionConfirmation {
    /// The question before the write, as the side `role` is on is asked it. A cancel's is the cards' own
    /// (`SessionCancelQuestion`): the coach is told when the person who booked cancels a session or withdraws
    /// a request, that person when the coach cancels or declines. A proposed time's decline says who is told,
    /// and its withdrawal that the session keeps its time.
    func question(as role: BookingRole) -> ConfirmQuestion {
        typealias Dashboard = AppBranding.Coaches.Dashboard
        typealias NewTime = AppBranding.Coaches.NewTime
        switch self {
        case .cancelSession:
            return ConfirmQuestion(SessionCancelQuestion(for: .session, as: role))
        case .cancelRequest:
            return ConfirmQuestion(SessionCancelQuestion(for: .request, as: role))
        case .declineRequest:
            return ConfirmQuestion(title: Dashboard.declineTitle,
                                   message: Dashboard.answerMessage,
                                   confirmTitle: Dashboard.decline,
                                   keepTitle: Dashboard.keepRequest)
        case .declineProposal:
            return ConfirmQuestion(title: NewTime.declineTitle,
                                   message: NewTime.declineMessage(tellingTheCoach: role != .coach),
                                   confirmTitle: NewTime.decline,
                                   keepTitle: NewTime.notNow)
        case .withdrawProposal:
            return ConfirmQuestion(title: NewTime.withdrawTitle,
                                   message: NewTime.withdrawMessage,
                                   confirmTitle: NewTime.withdraw,
                                   keepTitle: NewTime.notNow)
        }
    }
}

/// What a card of My sessions carries under its lines.
nonisolated enum SessionCardFoot: Equatable, Sendable {
    /// A session that is over: how it stands, and the way to rate it while it may be reviewed.
    case over(canRate: Bool)
    /// A confirmed session ahead: its mark, and its cancel while it can still be called off.
    case confirmed(canCancel: Bool)
    /// A request the coach has not answered: its withdrawal.
    case request
}

nonisolated extension Booking {
    /// The card's foot at `moment`. Whether the session is over is asked first, so a list read a while ago is
    /// judged by the clock, never by its status alone.
    func cardFoot(now moment: Date) -> SessionCardFoot {
        if isOver(now: moment) { return .over(canRate: canReview) }
        return status == .approved ? .confirmed(canCancel: canCancel(now: moment)) : .request
    }
}
