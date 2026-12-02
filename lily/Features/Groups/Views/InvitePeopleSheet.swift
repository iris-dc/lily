import SwiftUI

/// Invite people the caller shares a group or a game with into a group; the invitee answers from their inbox. A name
/// search over the candidates, one row per person with an Invite button that reads "Invited" once sent, and the
/// states around the list (`CandidateListView`). Mounts its own popup, since a sheet is drawn above the root's.
struct InvitePeopleSheet: View {
    @State private var viewModel: InvitePeopleViewModel
    private let errorCenter: ErrorCenter
    @Environment(\.dismiss) private var dismiss

    private typealias Copy = AppBranding.Groups.Invite

    init(viewModel: InvitePeopleViewModel, errorCenter: ErrorCenter) {
        _viewModel = State(initialValue: viewModel)
        self.errorCenter = errorCenter
    }

    var body: some View {
        NavigationStack {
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
                ToolbarItem(placement: .confirmationAction) {
                    Button(Copy.done) { dismiss() }
                        .lilyToolbarTextButton()
                }
            }
            .tint(Color.lilyAccent)
            .task { await viewModel.load() }
        }
        .errorPopup(errorCenter)
        .lilyFormSheet()
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    InvitePeopleSheet(viewModel: dependencies.makeInvitePeopleViewModel(for: MockGroupFixtures.make(now: .now)[0]),
                      errorCenter: dependencies.errorCenter)
}
