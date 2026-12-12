import VocalAudio
import VocalCore
import VocalEngines
import VocalSystem

@MainActor
final class FirstRunFlow {
    private let library: ModelLibrary
    private let permissions: SystemPermissions
    private let typingPrompt: TypingPrompt
    private let recorder: MicrophoneRecorder
    private let controller: DictationController
    private let pillPanel: PillPanelController
    private let signposts: ResponsivenessSignposts
    private var firstRun: FirstRunWindow?
    private var pillShown = false

    init(
        library: ModelLibrary, permissions: SystemPermissions, typingPrompt: TypingPrompt, recorder: MicrophoneRecorder,
        controller: DictationController, pillPanel: PillPanelController, signposts: ResponsivenessSignposts
    ) {
        self.library = library
        self.permissions = permissions
        self.typingPrompt = typingPrompt
        self.recorder = recorder
        self.controller = controller
        self.pillPanel = pillPanel
        self.signposts = signposts
    }

    var setupInFront: Bool { firstRun != nil || !pillShown }

    func begin() {
        if needsFirstRun {
            showFirstRun()
            signposts.endLaunch("first run shown instead")
        } else {
            showPill()
        }
    }

    func showFirstRun() {
        if let firstRun {
            firstRun.show()
            return
        }
        let firstRun = FirstRunWindow(
            library: library, permissions: permissions, typingPrompt: typingPrompt,
            onGranted: { [controller] in controller.accessGranted($0) },
            onClose: { [weak self] in self?.firstRunClosed() })
        self.firstRun = firstRun
        firstRun.show()
    }

    private var needsFirstRun: Bool {
        !library.modelInstalled || !permissions.micGranted || !permissions.typingGranted
    }

    private func firstRunClosed() {
        firstRun = nil
        recorder.prepareIfGranted()
        showPill()
    }

    private func showPill() {
        pillPanel.show()
        pillShown = true
        signposts.endLaunch("pill shown")
    }
}
