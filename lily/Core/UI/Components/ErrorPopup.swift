import SwiftUI

/// The single user-facing error surface. Mount it at the root and on the root of every sheet with
/// `.errorPopup(errorCenter)`: a sheet is drawn above the root, so the root copy alone would sit behind it.
/// Only the mount that appeared last draws, so the error never shows twice.
///
/// The whole message can be read at every text size. Where the words fit the room the presenter has, the popup
/// is as high as they are. Where they do not (a long message at the largest sizes, a sheet under the keyboard),
/// the popup takes the room there is and the words scroll inside it, the mark and the close button standing
/// still above them. At the accessibility sizes the words take the popup's whole width under those two, where
/// a column between them held a word or two to a line.
struct ErrorPopupView: View {
    let presented: PresentedError
    let onDismiss: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ViewThatFits(in: .vertical) {
            card(scrolls: false)
            card(scrolls: true)
        }
        .frame(maxWidth: DesignTokens.Layout.popupMaxWidth)
        .padding(.horizontal, DesignTokens.Spacing.lg)
    }

    /// The card as high as its words, or with the words scrolling in the room that is left. A swipe up
    /// dismisses it wherever it does not scroll the words instead.
    private func card(scrolls: Bool) -> some View {
        layout(scrolls: scrolls)
            .padding(DesignTokens.Spacing.lg)
            .lilyGlass(LilyTheme.tintedGlass(Color.lilyAccent.opacity(DesignTokens.Opacity.glassTint)),
                       in: .rect(cornerRadius: DesignTokens.Radius.card))
            .gesture(dismissSwipe, including: scrolls ? .subviews : .all)
            .accessibilityElement(children: scrolls ? .contain : .combine)
    }

    @ViewBuilder
    private func layout(scrolls: Bool) -> some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                HStack(alignment: .center) {
                    mark
                    Spacer(minLength: 0)
                    dismissButton
                }
                .contentShape(.rect)
                .gesture(dismissSwipe, including: scrolls ? .all : .subviews)
                words(scroll: scrolls)
            }
        } else {
            HStack(alignment: .top, spacing: DesignTokens.Spacing.md) {
                mark
                words(scroll: scrolls)
                Spacer(minLength: 0)
                dismissButton
            }
        }
    }

    private var mark: some View {
        Image(systemName: DesignTokens.Symbols.error)
            .font(.title3)
            .foregroundStyle(Color.lilyAccent)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private func words(scroll: Bool) -> some View {
        let words = VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Text(presented.message.title).font(.headline)
            Text(presented.message.body).font(.subheadline).foregroundStyle(.secondary)
        }
        if scroll {
            ScrollView {
                words.frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
            .accessibilityIdentifier(AccessibilityIdentifiers.errorPopupScroll)
        } else {
            words.fixedSize(horizontal: false, vertical: true)
        }
    }

    private var dismissButton: some View {
        Button(action: onDismiss) {
            Image(systemName: DesignTokens.Symbols.dismiss)
                .font(.footnote.weight(.bold))
                .frame(width: DesignTokens.Layout.controlHeight, height: DesignTokens.Layout.controlHeight)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(AppBranding.dismissAction)
    }

    private var dismissSwipe: some Gesture {
        DragGesture(minimumDistance: DesignTokens.Layout.swipeDismissDistance).onEnded { value in
            if value.translation.height < 0 { onDismiss() }
        }
    }
}

private struct ErrorPopupModifier: ViewModifier {
    let errorCenter: ErrorCenter
    @State private var presenter = UUID()

    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            if errorCenter.isTopPresenter(presenter), let presented = errorCenter.current {
                ErrorPopupView(presented: presented) { errorCenter.dismiss(presented.id) }
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .task(id: presented.id) {
                        guard let delay = errorCenter.autoDismissDelay(for: presented) else { return }
                        try? await Task.sleep(for: delay)
                        guard !Task.isCancelled else { return }
                        errorCenter.dismiss(presented.id)
                    }
            }
        }
        .animation(.spring(duration: DesignTokens.Duration.normal), value: errorCenter.current?.id)
        .onAppear { errorCenter.beginPresenting(presenter) }
        .onDisappear { errorCenter.endPresenting(presenter) }
    }
}

extension View {
    func errorPopup(_ errorCenter: ErrorCenter) -> some View {
        modifier(ErrorPopupModifier(errorCenter: errorCenter))
    }
}
