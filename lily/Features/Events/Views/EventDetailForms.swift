import SwiftUI

/// The edit form of the game a detail shows, as a page of the stack that detail stands on. It carries the detail's
/// own model, so whichever registration builds the page, the saved game goes back to the detail that asked.
nonisolated struct EventEditDestination: Hashable {
    let detail: EventDetailViewModel

    static func == (lhs: EventEditDestination, rhs: EventEditDestination) -> Bool {
        lhs.detail === rhs.detail
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(ObjectIdentifier(detail))
    }
}

/// The invite list of a game, as a page of the stack its detail stands on.
nonisolated struct EventInviteDestination: Hashable {
    let eventID: String
}

extension View {
    /// The forms a game's detail raises: its host's edit and the invite list. Each is a sheet, except where the
    /// detail stands in a sheet itself (the profile's): there it is a page pushed on that sheet's stack.
    func eventDetailForms(editing: Binding<Bool>,
                          inviting: Binding<Bool>,
                          of viewModel: EventDetailViewModel,
                          dependencies: AppDependencies) -> some View {
        modifier(EventDetailForms(isEditing: editing, isInviting: inviting, viewModel: viewModel, dependencies: dependencies))
    }
}

/// A flag only says which form was asked for. On a sheet's stack it is answered with a push and cleared at once,
/// as an opened room is (`chatDestination`); anywhere else it presents the form's sheet.
private struct EventDetailForms: ViewModifier {
    @Binding var isEditing: Bool
    @Binding var isInviting: Bool
    let viewModel: EventDetailViewModel
    let dependencies: AppDependencies
    @Environment(\.stackPush) private var stackPush

    func body(content: Content) -> some View {
        if let stackPush, stackPush.standsInSheet {
            content
                .onChange(of: isEditing) { _, asked in
                    guard asked else { return }
                    stackPush(EventEditDestination(detail: viewModel))
                    isEditing = false
                }
                .onChange(of: isInviting) { _, asked in
                    guard asked else { return }
                    stackPush(EventInviteDestination(eventID: viewModel.event.id))
                    isInviting = false
                }
                .navigationDestination(for: EventEditDestination.self) { destination in
                    EditEventPage(viewModel: editModel(for: destination.detail))
                }
                .navigationDestination(for: EventInviteDestination.self) { destination in
                    InvitePeoplePage(viewModel: dependencies.makeEventInvitePeopleViewModel(for: destination.eventID))
                }
        } else {
            content
                .sheet(isPresented: $isEditing) {
                    EditEventSheet(viewModel: editModel(for: viewModel), errorCenter: dependencies.errorCenter)
                }
                .sheet(isPresented: $isInviting) {
                    InvitePeopleSheet(viewModel: dependencies.makeEventInvitePeopleViewModel(for: viewModel.event.id),
                                      errorCenter: dependencies.errorCenter)
                }
        }
    }

    /// The saved event comes back through `accept`, so the detail and the list behind it change at once.
    private func editModel(for detail: EventDetailViewModel) -> EditEventViewModel {
        dependencies.makeEditEventViewModel(for: detail.event, onChange: detail.accept)
    }
}
