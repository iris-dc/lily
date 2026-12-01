import SwiftUI

/// Toggle chip for multiple choice inside forms and panels, in the shared selection look (accent glass when on).
/// It draws its own interactive glass so the tint animates while the capsule stays chip-sized; the hit area is a
/// full control height.
struct ChoiceChip: View {
    let title: String
    var systemImage: String?
    let isSelected: Bool
    var size: Size = .regular
    let action: () -> Void

    enum Size {
        /// Caption-sized, for forms and panels.
        case regular
        /// A size up, for a screen that is all chips.
        case large
    }

    var body: some View {
        Button(action: action) {
            chip.tappableLabel()
        }
        .buttonStyle(.plain)
        .lilyHoverable()
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder private var chip: some View {
        let glass = LilyTheme.selectionGlass(isSelected: isSelected).interactive()
        let inked = label.foregroundStyle(LilyTheme.selectionLabelColor(isSelected: isSelected))
        switch size {
        case .regular: inked.lilyChip(glass)
        case .large: inked.lilyLargeChip(glass)
        }
    }

    /// The style is explicit because a `Form` row restyles labels for its icon column, which squeezed chip titles to
    /// nothing and wrapped them one character per line.
    @ViewBuilder private var label: some View {
        if let systemImage {
            Label(title, systemImage: systemImage).labelStyle(.titleAndIcon)
        } else {
            Text(title)
        }
    }
}
