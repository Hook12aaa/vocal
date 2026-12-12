import ApplicationServices
import AVFoundation
import VocalSystem

private enum AccessibilityTrustOption {
    static let promptKeyAvoidingTheMutableImportedGlobal = "AXTrustedCheckOptionPrompt"
}

extension SystemPermissions {
    @MainActor
    func askForTyping() {
        let promptingCheckThatListsVocalInAccessibility = [AccessibilityTrustOption.promptKeyAvoidingTheMutableImportedGlobal: true] as CFDictionary
        guard !AXIsProcessTrustedWithOptions(promptingCheckThatListsVocalInAccessibility) else { return }
        openPrivacyPane(.accessibility)
    }

    @MainActor
    func askForMic() async {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .notDetermined:
            if !(await requestMic()) { openPrivacyPane(.microphone) }
        case .authorized:
            return
        case .denied, .restricted:
            openPrivacyPane(.microphone)
        @unknown default:
            openPrivacyPane(.microphone)
        }
    }
}
