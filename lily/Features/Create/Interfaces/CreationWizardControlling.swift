import Foundation

/// What the creation wizard's pages and chrome need from the shell model, kind-agnostic, so a page is generic over
/// its own kind's draft-editing view model alone and never over the other kinds' (the concrete
/// `CreationWizardModel` is generic over all three; only the composition root names its parameters). The seam
/// itself is every wizard's (`WizardControlling`); this names it for the creation flow's steps.
typealias CreationWizardControlling = WizardControlling<CreationStep>
