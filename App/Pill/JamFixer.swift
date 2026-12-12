import AppKit
import VocalAppCore
import VocalCore
import VocalSystem

@MainActor
final class JamFixer {
    private let permissions: SystemPermissions
    private let typingPrompt: TypingPrompt
    private let controller: DictationController
    private let takesRoot: URL
    private let showFirstRun: () -> Void
    private let showPanel: () -> Void

    init(
        permissions: SystemPermissions, typingPrompt: TypingPrompt, controller: DictationController, takesRoot: URL,
        showFirstRun: @escaping () -> Void, showPanel: @escaping () -> Void
    ) {
        self.permissions = permissions
        self.typingPrompt = typingPrompt
        self.controller = controller
        self.takesRoot = takesRoot
        self.showFirstRun = showFirstRun
        self.showPanel = showPanel
    }

    func fix(_ reason: JamReason) {
        switch JamAction(reason) {
        case .askForMic:
            Task {
                await permissions.askForMic()
                if permissions.micGranted { controller.accessGranted(.mic) }
            }
        case .askForTyping:
            guard typingPrompt.askUnlessTooSoon() else { return }
            if permissions.typingGranted { controller.accessGranted(.typing) }
        case .showFirstRun:
            showFirstRun()
        case .showPanel:
            showPanel()
        case .retryFailedTake:
            controller.retryFailedTake()
        case .revealTakes:
            NSWorkspace.shared.activateFileViewerSelecting([takesRoot])
        }
    }
}
