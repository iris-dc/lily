import SwiftUI

/// A session's own page, for the person who booked and for the coach, through `LoaderScreen`: titled at once, it
/// draws the booking its opener or the caller's bookings hold and fades in one that had to be read; a booking that
/// is gone says so, and a read that failed with nothing to draw offers a retry. The view model decides what is
/// offered at the minute the page is drawn at, which the system's minute tick moves on, so the answers and the
/// cancel leave when the session's start passes. This hosts what the page presents: its two sheets, one at a
/// time (the system's calendar editor and the invitation a coach approves a request on), and the question before
/// a cancel, a decline, or a proposed time's decline or withdrawal. The chat and the page of free starts for a
/// new time are not the page's to present: the view model hands them on to the tab's path. The booking is read
/// on the first appearance, whenever anything of coaches changed and each time the app is on the page again
/// after it was in the background: what happened to the booking meanwhile reaches the page by no notice. The
/// root view counts the app's stays (`AppStays`), so a page that was covered while the app was away finds its
/// copy old when it appears again, and reads then.
struct SessionPageView: View {
    @State private var viewModel: SessionPageViewModel
    @State private var isAddingToCalendar = false
    @Environment(\.scenePhase) private var scenePhase
    private let dependencies: AppDependencies

    private typealias Copy = AppBranding.Coaches.SessionPage

    /// What one run of the page's task is for: a change to anything of coaches, or the scene active again. The
    /// model decides whether the run reads.
    private struct Occasion: Hashable {
        let version: Int
        let isActive: Bool
    }

    private var occasion: Occasion {
        Occasion(version: dependencies.coachChanges.version, isActive: scenePhase == .active)
    }

    init(viewModel: SessionPageViewModel, dependencies: AppDependencies) {
        _viewModel = State(initialValue: viewModel)
        self.dependencies = dependencies
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        let occasion = occasion
        return LoaderScreen(title: Copy.title, phase: viewModel.phase, gone: gone, failed: failed) {
            if let booking = viewModel.booking {
                // The system redraws the page at the start of each minute; the page runs no timer of its own.
                TimelineView(.everyMinute) { minute in
                    SessionPageContent(booking: booking,
                                       viewModel: viewModel,
                                       moment: minute.date,
                                       dependencies: dependencies,
                                       onAddToCalendar: { isAddingToCalendar = true },
                                       onRate: { dependencies.reviewPrompt.open(booking) })
                }
            }
        }
        .task(id: occasion) {
            guard occasion.isActive else { return }
            await viewModel.loadIfStale()
        }
        .sheet(isPresented: $isAddingToCalendar) {
            if let draft = viewModel.calendarDraft {
                dependencies.calendarEditor.editor(for: draft)
            }
        }
        .sheet(item: $viewModel.inviting) { booking in
            let invite = dependencies.makeApproveInviteViewModel(for: booking) { message in
                await viewModel.approve(message: message)
            }
            ApproveInviteSheet(viewModel: invite, errorCenter: dependencies.errorCenter)
        }
        .alert(item: $viewModel.confirmation,
               title: { question(for: $0).title },
               actions: { confirmation in
                   let asked = question(for: confirmation)
                   Button(asked.confirm, role: .destructive) {
                       Task { await viewModel.confirm(confirmation) }
                   }
                   Button(asked.keep, role: .cancel) {}
               },
               message: { Text(question(for: $0).message) })
    }

    /// The bookings route's copy for a booking that is not there for the caller.
    private var gone: EmptyStateView {
        let copy = ErrorMessageMapper.message(for: .bookingNotFound)
        return EmptyStateView(symbolName: DesignTokens.Symbols.coaches, title: copy.title, message: copy.body)
    }

    /// The popup said what went wrong; the screen offers the retry, which gives way to the wait while it runs.
    private var failed: EmptyStateView {
        .loadFailed(title: ErrorMessageMapper.message(for: .bookingsUnavailable).title,
                    message: AppBranding.Groups.loadFailedMessage,
                    actionTitle: AppBranding.Groups.tryAgain) {
            Task { await viewModel.retry() }
        }
    }

    /// The centred question before a write that cannot be taken back, in the words the cards ask it with: the
    /// coach is told when the person who booked cancels a session or withdraws a request, that person when the
    /// coach cancels or declines. A proposed time's decline says who is told, and with its withdrawal that the
    /// session keeps its time.
    private func question(for confirmation: SessionConfirmation) -> Question {
        typealias Dashboard = AppBranding.Coaches.Dashboard
        typealias NewTime = AppBranding.Coaches.NewTime
        switch confirmation {
        case .cancelSession:
            return cancelQuestion(.session)
        case .cancelRequest:
            return cancelQuestion(.request)
        case .declineRequest:
            return Question(title: Dashboard.declineTitle,
                            confirm: Dashboard.decline,
                            keep: Dashboard.keepRequest,
                            message: Dashboard.answerMessage)
        case .declineProposal:
            return Question(title: NewTime.declineTitle,
                            confirm: NewTime.decline,
                            keep: NewTime.notNow,
                            message: NewTime.declineMessage(tellingTheCoach: viewModel.role != .coach))
        case .withdrawProposal:
            return Question(title: NewTime.withdrawTitle,
                            confirm: NewTime.withdraw,
                            keep: NewTime.notNow,
                            message: NewTime.withdrawMessage)
        }
    }

    /// A cancel's question is the cards' own, built where theirs is.
    private func cancelQuestion(_ cancel: SessionCancel) -> Question {
        let asked = SessionCancelQuestion(for: cancel, as: viewModel.role)
        return Question(title: asked.title, confirm: asked.confirmTitle, keep: asked.keepTitle, message: asked.message)
    }

    private struct Question {
        let title: String
        let confirm: String
        let keep: String
        let message: String
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    let destination = SessionDestination(bookingID: MockCoachFixtures.callerUpcomingBookingID, role: .booker)
    NavigationStack {
        SessionPageView(viewModel: dependencies.makeSessionPageViewModel(for: destination), dependencies: dependencies)
    }
}
