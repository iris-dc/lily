import CoreLocation
import EventKit
import EventKitUI
import SwiftUI
import UIKit

/// `CalendarEditing` over EventKitUI's own editor. The editor is hosted by the system outside the app's process,
/// so presenting it needs no calendar permission and no usage text: the event it is handed belongs to a store the
/// app never reads from, and the user saves it or lets it go there, by the editor's own Add and Cancel alone.
struct SystemCalendarEditor: CalendarEditing {
    let logger: any Logging

    func editor(for draft: CalendarDraft) -> some View {
        CalendarEventEditor(draft: draft, logger: logger)
            .ignoresSafeArea()
            // A swipe would lower the sheet round the editor, past its question about what was typed.
            .interactiveDismissDisabled()
    }
}

/// `EKEventEditViewController` for a new event filled in from a draft; it lowers its sheet when the user is done.
struct CalendarEventEditor: UIViewControllerRepresentable {
    let draft: CalendarDraft
    let logger: any Logging
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let store = EKEventStore()
        let controller = EKEventEditViewController()
        controller.eventStore = store
        controller.event = Self.event(from: draft, in: store)
        controller.editViewDelegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: EKEventEditViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(logger: logger) { dismiss() }
    }

    /// The place goes in by name and as a structured location, whose spot gives the calendar its map; a draft
    /// without a place makes an event without one.
    static func event(from draft: CalendarDraft, in store: EKEventStore) -> EKEvent {
        let event = EKEvent(eventStore: store)
        event.title = draft.title
        event.startDate = draft.start
        event.endDate = draft.end
        event.timeZone = draft.timeZone
        if let name = draft.locationName, let coordinate = draft.coordinate {
            event.location = name
            let place = EKStructuredLocation(title: name)
            place.geoLocation = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
            event.structuredLocation = place
        }
        return event
    }

    final class Coordinator: NSObject, @MainActor EKEventEditViewDelegate {
        private let logger: any Logging
        private let dismiss: () -> Void

        init(logger: any Logging, dismiss: @escaping () -> Void) {
            self.logger = logger
            self.dismiss = dismiss
        }

        /// The delegate lowers the editor: the system leaves that to whoever presented it.
        func eventEditViewController(_ controller: EKEventEditViewController,
                                     didCompleteWith action: EKEventEditViewAction) {
            logger.info(.ui, "Calendar editor closed, \(action == .saved ? "the event saved" : "nothing saved")")
            dismiss()
        }
    }
}
