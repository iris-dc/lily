import AVFoundation
import Testing
import UIKit
@testable import lily

/// The camera behind the person's leave to use it: who is asked, who gets the camera, and what stands where
/// the camera would be for someone who refused it.
@MainActor
struct CameraAccessTests {
    @MainActor
    private final class FakeCameraAccess: CameraAccess {
        var permission: CameraPermission
        var answer: CameraPermission
        private(set) var requestCount = 0

        init(_ permission: CameraPermission, answer: CameraPermission = .authorized) {
            self.permission = permission
            self.answer = answer
        }

        func request() async -> CameraPermission {
            requestCount += 1
            permission = answer
            return answer
        }
    }

    @Test func aRefusalAndARestrictionAreBothRefusedAndOnlyNeverAskedIsAsked() {
        #expect(SystemCameraAccess.permission(for: .authorized) == .authorized)
        #expect(SystemCameraAccess.permission(for: .notDetermined) == .notDetermined)
        #expect(SystemCameraAccess.permission(for: .denied) == .denied)
        #expect(SystemCameraAccess.permission(for: .restricted) == .denied)
        #expect(CameraStanding(.authorized) == .camera && CameraStanding(.denied) == .refused)
        #expect(CameraStanding(.notDetermined) == .asking)
    }

    /// Someone who refused the camera gets a word and the way to the settings where the system's camera would
    /// draw a black viewfinder, and is not asked again.
    @Test func aRefusedCameraIsNeverOpenedAndNobodyIsAskedTwice() async {
        let access = FakeCameraAccess(.denied)
        let gate = CameraGate(access: access)
        #expect(gate.standing == .refused)

        await gate.ask()

        #expect(gate.standing == .refused && access.requestCount == 0)
    }

    /// Someone never asked is asked by the app before any camera is made, and a "Don't Allow" leads to the same
    /// word, not to the camera.
    @Test(arguments: [CameraPermission.denied, .authorized])
    func someoneNeverAskedIsAskedFirstAndTheirAnswerDecides(answer: CameraPermission) async {
        let access = FakeCameraAccess(.notDetermined, answer: answer)
        let gate = CameraGate(access: access)
        #expect(gate.standing == .asking, "no camera before the answer")

        await gate.ask()
        await gate.ask()

        #expect(gate.standing == CameraStanding(answer) && access.requestCount == 1)
    }

    @Test func someoneWhoAllowsTheCameraGetsItAtOnce() async {
        let access = FakeCameraAccess(.authorized)
        let gate = CameraGate(access: access)

        await gate.ask()

        #expect(gate.standing == .camera && access.requestCount == 0)
        #expect(CameraGate(access: nil).standing == .camera, "a preview without the root's access opens the camera as before")
    }

    @Test func theRefusedPagesMarkExists() {
        #expect(UIImage(systemName: DesignTokens.Symbols.cameraRefused) != nil)
    }

    @Test func theRootHandsTheSystemsCameraAccessToEveryScreen() async {
        let dependencies = await makeSignedInMockDependencies()
        #expect(dependencies.cameraAccess is SystemCameraAccess)
    }
}
