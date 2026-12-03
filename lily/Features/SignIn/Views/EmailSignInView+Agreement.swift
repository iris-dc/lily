import SwiftUI

/// The sign-up form's agreement footnote and its two document links.
extension EmailSignInView {
    /// Stand-ins formatted into the agreement copy in place of the two document names (`InviteSentence`'s pattern).
    private static let termsMarker = "\u{FFFC}1"
    private static let privacyMarker = "\u{FFFC}2"

    /// "By creating an account you agree to the Terms of use and Privacy policy": one localized sentence whose two
    /// names are tappable runs pushing the in-app documents over the form. Ink and underlined, not the accent, which
    /// never colours text below the headline size; each language orders the sentence its own way around the names.
    var agreementFootnote: some View {
        Text(agreementText)
            .font(LilyTheme.Fonts.caption)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .environment(\.openURL, OpenURLAction { url in
                guard let document = LegalDocument(agreementURL: url) else { return .systemAction }
                openLegal(document)
                return .handled
            })
            .accessibilityIdentifier(AccessibilityIdentifiers.authAgreement)
    }

    private var agreementText: AttributedString {
        var text = AttributedString(AppBranding.signUpAgreement(terms: Self.termsMarker, privacy: Self.privacyMarker))
        replaceMarker(Self.termsMarker,
                      with: AppBranding.Moderation.termsLink,
                      opening: AppConfig.Legal.termsLink,
                      in: &text)
        replaceMarker(Self.privacyMarker,
                      with: AppBranding.Moderation.privacyLink,
                      opening: AppConfig.Legal.privacyLink,
                      in: &text)
        return text
    }

    private func replaceMarker(_ marker: String, with name: String, opening url: URL, in text: inout AttributedString) {
        guard let range = text.range(of: marker) else { return }
        var link = AttributedString(name)
        link.link = url
        link.underlineStyle = .single
        link.foregroundColor = Color.lilyInk
        text.replaceSubrange(range, with: link)
    }
}
