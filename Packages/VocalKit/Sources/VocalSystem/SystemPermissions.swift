import AppKit
import AVFoundation
import ApplicationServices
import VocalCore

public struct SystemPermissions: PermissionChecking {
    public init() {}

    public var micGranted: Bool {
        AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
    }

    public var typingGranted: Bool {
        AXIsProcessTrusted()
    }

    public func requestMic() async -> Bool {
        await AVCaptureDevice.requestAccess(for: .audio)
    }

    @MainActor
    public func openPrivacyPane(_ pane: PrivacyPane) {
        NSWorkspace.shared.open(pane.url)
    }
}
