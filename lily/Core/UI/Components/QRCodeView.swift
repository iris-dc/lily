import CoreImage.CIFilterBuiltins
import SwiftUI

/// A QR code made on the device by CoreImage's generator: nothing is asked of the network, and what the code
/// holds leaves the device only when someone scans it.
enum QRCodeImage {
    /// The code of `text`: dark modules on white, each `AppConfig.QRCodes.pixelsPerModule` pixels wide with hard
    /// edges, the generator's own margin around them. `nil` when the generator cannot hold the text.
    static func make(encoding text: String) -> CGImage? {
        let generator = CIFilter.qrCodeGenerator()
        generator.message = Data(text.utf8)
        generator.correctionLevel = AppConfig.QRCodes.correctionLevel
        guard let modules = generator.outputImage else { return nil }
        let scale = CGFloat(AppConfig.QRCodes.pixelsPerModule)
        // Nearest neighbour: a module's edge is information, and smoothing would blur it.
        let scaled = modules.samplingNearest().transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        return CIContext().createCGImage(scaled, from: scaled.extent)
    }
}

/// A QR code on a light tile of its own, with room around it: a scanner reads dark modules on a light ground,
/// so the code never stands on the aurora or on glass. It is as wide as `DesignTokens.Layout.qrCodeSide` where
/// there is room and narrower where there is not, always square, and scaled without smoothing.
struct QRCodeView: View {
    let image: CGImage
    /// What the code is of, for VoiceOver.
    let label: String

    var body: some View {
        Image(image, scale: 1, label: Text(label))
            .interpolation(.none)
            .resizable()
            .scaledToFit()
            .frame(maxWidth: DesignTokens.Layout.qrCodeSide)
            .padding(DesignTokens.Layout.qrCodeMargin)
            .background(Color.white, in: .rect(cornerRadius: DesignTokens.Radius.card))
    }
}

#if DEBUG
#Preview {
    ContentScreen {
        if let image = QRCodeImage.make(encoding: "https://iskra.red/coach/preview") {
            QRCodeView(image: image, label: "QR code")
        }
    }
}
#endif
