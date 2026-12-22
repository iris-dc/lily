import PhotosUI
import SwiftUI

/// The system's photo library as a page pushed on the stack it is opened from, not a sheet over it: a sheet never
/// presents another. With a limit of one a tap picks; with more the bar's Add takes what is selected, counted as
/// it is tapped: the library's own confirm is off, so there is one button to finish with, not two. The library
/// runs out of process, so the app sees only what was picked.
struct PhotoLibraryPage: View {
    /// How many pictures may be picked.
    let limit: Int
    /// The picked pictures' bytes, in the order they were chosen; `unread` counts the ones whose bytes could not
    /// be had beside them.
    let onPick: (_ pictures: [Data], _ unread: Int) -> Void
    /// A pick none of whose bytes could be read (a picture still in iCloud with no connection).
    let onFailure: () -> Void
    @State private var selection: [PhotosPickerItem] = []
    @State private var reading: Task<Void, Never>?
    private var isReading: Bool { reading != nil }

    var body: some View {
        PhotosPicker(selection: $selection,
                     maxSelectionCount: limit,
                     selectionBehavior: limit == 1 ? .default : .continuousAndOrdered,
                     matching: .images,
                     preferredItemEncoding: .current) {
            EmptyView()
        }
        .photosPickerStyle(.inline)
        .photosPickerDisabledCapabilities(.selectionActions)
        .photosPickerAccessoryVisibility(.hidden, edges: .bottom)
        .ignoresSafeArea(edges: .bottom)
        .disabled(isReading)
        .navigationTitle(AppBranding.Photos.libraryTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if limit > 1 {
                ToolbarItem(placement: .confirmationAction) {
                    Button(AppBranding.Photos.add(selection.count), action: startReading)
                        .lilyToolbarTextButton()
                        .disabled(selection.isEmpty || isReading)
                        .accessibilityIdentifier(AccessibilityIdentifiers.photoLibraryAdd)
                }
            }
        }
        .onChange(of: selection) {
            if limit == 1, !selection.isEmpty { startReading() }
        }
        // A read that outlived the page would hand its pictures to a stack that has moved on.
        .onDisappear { reading?.cancel() }
    }

    private func startReading() {
        guard !isReading else { return }
        let picked = selection
        reading = Task {
            defer { reading = nil }
            var pictures: [Data] = []
            for item in picked {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    pictures.append(data)
                }
            }
            guard !Task.isCancelled else { return }
            selection = []
            if pictures.isEmpty {
                onFailure()
            } else {
                onPick(pictures, picked.count - pictures.count)
            }
        }
    }
}
