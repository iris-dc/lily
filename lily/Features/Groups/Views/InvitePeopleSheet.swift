import SwiftUI

/// Invite people the caller shares a group or a game with into a group; the invitee answers from their inbox. The
/// invite page in a sheet of its own, with Done. Mounts its own popup, since a sheet is drawn above the root's.
struct InvitePeopleSheet: View {
    let viewModel: InvitePeopleViewModel
    let errorCenter: ErrorCenter

    var body: some View {
        NavigationStack {
            InvitePeoplePage(viewModel: viewModel, closesWithDone: true)
        }
        .errorPopup(errorCenter)
        .lilyFormSheet()
    }
}

/// A name search over the candidates, one row per person with an Invite button that reads "Invited" once sent, and
/// the states around the list (`CandidateListView`). At a sheet's root it carries Done; pushed on a stack (by a
/// detail that stands in a sheet itself) the bar's back button is the way out.
struct InvitePeoplePage: View {
    @State private var viewModel: InvitePeopleViewModel
    private let closesWithDone: Bool
    @Environment(\.dismiss) private var dismiss

    private typealias Copy = AppBranding.Groups.Invite

    init(viewModel: InvitePeopleViewModel, closesWithDone: Bool = false) {
        _viewModel = State(initialValue: viewModel)
        self.closesWithDone = closesWithDone
    }

    var body: some View {
        ContentScreen {
            CandidateListView(content: viewModel.content,
                              candidates: viewModel.visible,
                              query: $viewModel.query,
                              showsSearch: viewModel.showsSearch,
                              emptyTitle: Copy.emptyTitle,
                              onRetry: { Task { await viewModel.load() } },
                              row: { candidate in
                                  InviteCandidateRow(candidate: candidate) {
                                      Task { await viewModel.invite(candidate) }
                                  }
                              })
                .readableColumn()
        }
        .navigationTitle(Copy.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if closesWithDone {
                ToolbarItem(placement: .confirmationAction) {
                    Button(Copy.done) { dismiss() }
                        .lilyToolbarTextButton()
                }
            }
        }
        .tint(Color.lilyAccent)
        .task { await viewModel.load() }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    InvitePeopleSheet(viewModel: dependencies.makeInvitePeopleViewModel(for: MockGroupFixtures.make(now: .now)[0]),
                      errorCenter: dependencies.errorCenter)
}
#endif
