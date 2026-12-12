import AppKit
import Combine
import TapeUI
import VocalCore
import VocalSystem

@MainActor
final class ClipboardAccess {
    private let model: JCardPanelModel
    private let permissions: SystemPermissions
    private var turnOnTried = false
    private var subscriptions: Set<AnyCancellable> = []

    init(model: JCardPanelModel, permissions: SystemPermissions) {
        self.model = model
        self.permissions = permissions
        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
            .sink { [weak self] _ in
                MainActor.assumeIsolated { self?.refresh() }
            }
            .store(in: &subscriptions)
    }

    static var initialAskState: ClipboardAskState {
        askState(turnOnTried: false)
    }

    private static func askState(turnOnTried: Bool) -> ClipboardAskState {
        ClipboardAskState(access: PasteboardAccessState.of(.general), turnOnTried: turnOnTried)
    }

    func refresh() {
        model.clipboard = Self.askState(turnOnTried: turnOnTried)
    }

    func turnOn() {
        PasteboardAccessState.askByReading(.general)
        turnOnTried = true
        refresh()
    }

    func openSettings() {
        permissions.openPrivacyPane(.pasteboard)
    }
}
