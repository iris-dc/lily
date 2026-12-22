import SwiftUI

/// The caller's photo on a page of its own, pushed from the profile's circle: the photo large (the initials until
/// there is one), and under it the library, the camera where the device has one, and the removal while there is a
/// photo to remove. A picked picture goes on to the framing page; once framed, the upload runs here, its share
/// drawn as a line under the circle, and until it settles nothing leads away from the page.
struct ProfilePhotoScreen: View {
    let model: ProfilePhotoModel
    /// Pushes one of the photo's own pages on the sheet's stack.
    let open: (ProfilePhotoStep) -> Void
    @State private var isConfirmingRemoval = false

    private typealias Copy = AppBranding.Photos

    var body: some View {
        ContentScreen {
            VStack(spacing: DesignTokens.Spacing.xl) {
                Spacer(minLength: 0)
                AvatarCircle(initials: model.displayName?.initials ?? "",
                             systemImage: model.displayName == nil ? DesignTokens.Symbols.profile : nil,
                             size: DesignTokens.Layout.photoPageAvatar,
                             photo: model.photo)
                progress
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, DesignTokens.Layout.screenMargin)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.profilePhotoPage)
        .navigationTitle(Copy.title)
        .navigationBarBackButtonHidden(model.isBusy)
        .interactiveDismissDisabled(model.isBusy)
        .safeAreaInset(edge: .bottom) { actions }
        .alert(Copy.removeDialogTitle, isPresented: $isConfirmingRemoval) {
            Button(Copy.remove, role: .destructive) { Task { await model.remove() } }
            Button(AppBranding.Forms.cancel, role: .cancel) {}
        }
    }

    /// The line keeps its room whether or not an upload is out, so the circle never moves when one starts.
    private var progress: some View {
        ProgressLine(progress: model.uploadShare ?? 0, label: Copy.uploading)
            .frame(width: DesignTokens.Layout.photoProgressWidth)
            .opacity(model.uploadShare == nil ? 0 : 1)
            .accessibilityHidden(model.uploadShare == nil)
            .accessibilityIdentifier(AccessibilityIdentifiers.profilePhotoProgress)
    }

    private var actions: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            Button(Copy.chooseFromLibrary, action: chooseFromLibrary)
                .lilyProminentButton()
                .accessibilityIdentifier(AccessibilityIdentifiers.profilePhotoLibrary)
            if model.offersCamera {
                Button(Copy.takePhoto) { open(.camera) }
                    .lilyGlassButton(labelColor: .lilyInk)
                    .accessibilityIdentifier(AccessibilityIdentifiers.profilePhotoCamera)
            }
            if model.photo != nil {
                Button(Copy.remove, role: .destructive) { isConfirmingRemoval = true }
                    .lilyTextButton(color: .red)
                    .accessibilityIdentifier(AccessibilityIdentifiers.profilePhotoRemove)
            }
        }
        .disabled(model.isBusy)
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
        .padding(.bottom, DesignTokens.Spacing.md)
        .readableColumn()
    }

    /// The library page, or in a run without system pickers the stand-in picture, straight to the framing page.
    private func chooseFromLibrary() {
        if let standIn = model.standInPick {
            model.pick(standIn)
            open(.crop)
        } else {
            open(.library)
        }
    }
}

/// The pages of the caller's photo on the profile sheet's stack: the photo's own, and the three it opens. A picked
/// or shot picture goes on to the framing page, and "Use photo" comes back to the photo's page, where the upload
/// is seen.
private struct ProfilePhotoPages: ViewModifier {
    let model: ProfilePhotoModel
    @Binding var path: NavigationPath
    /// How deep the photo's page stands on the stack, so the pages over it can be taken off down to it.
    @State private var pageDepth = 0

    func body(content: Content) -> some View {
        content.navigationDestination(for: ProfilePhotoStep.self, destination: page)
    }

    @ViewBuilder
    private func page(_ step: ProfilePhotoStep) -> some View {
        switch step {
        case .page:
            // The depth is taken as a page is opened from the photo's: an appearance is also what a swipe back
            // that was called off looks like.
            ProfilePhotoScreen(model: model) { step in
                pageDepth = path.count
                path.append(step)
            }
        case .library:
            PhotoLibraryPage(limit: 1,
                             onPick: { pictures, _ in frame(pictures.first) },
                             onFailure: {
                                 returnToPage()
                                 model.reportFailedPick()
                             })
        case .camera:
            CameraPage { shot in frame(shot) }
        case .crop:
            if let data = model.picked {
                PhotoCropScreen(data: data,
                                onUse: { crop in
                                    returnToPage()
                                    Task { await model.use(crop: crop) }
                                },
                                onUnreadable: {
                                    returnToPage()
                                    model.reportUnreadablePick()
                                })
            }
        }
    }

    /// The picked picture takes the place of the page it was picked on, so Back from the framing page is the
    /// photo's page and not an empty camera.
    private func frame(_ data: Data?) {
        // Only from the library or the camera while it still stands over the photo's page.
        guard let data, path.count > pageDepth else { return }
        model.pick(data)
        returnToPage()
        path.append(ProfilePhotoStep.crop)
    }

    private func returnToPage() {
        let extra = path.count - pageDepth
        if extra > 0 { path.removeLast(extra) }
    }
}

extension View {
    /// On the profile sheet's stack: registers the caller's photo pages.
    func profilePhotoPages(model: ProfilePhotoModel, path: Binding<NavigationPath>) -> some View {
        modifier(ProfilePhotoPages(model: model, path: path))
    }
}
