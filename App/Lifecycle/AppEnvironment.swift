import AppKit
import Foundation
import TapeUI
import VocalAppCore
import VocalAudio
import VocalCore
import VocalEngines
import VocalSystem

private enum AppEnvironmentError: Error {
    case missingBundleIdentifier
}

@MainActor
final class AppEnvironment {
    let preferences: Preferences
    let permissions = SystemPermissions()
    let typingPrompt: TypingPrompt
    let directories: VocalDirectories
    let takeStore: TakeStore
    let history: DictationHistory
    let historyChanges: HistoryChanges
    let inserter: PasteboardInserter
    let modelStore: ModelStore
    let recorder: MicrophoneRecorder
    let transcriber: WarmTranscriber
    let controller: DictationController
    let pill: PillViewModel
    let library: ModelLibrary
    let frontmostTracker: FrontmostAppTracker

    init(defaults: UserDefaults) throws {
        guard let ownBundleID = Bundle.main.bundleIdentifier else { throw AppEnvironmentError.missingBundleIdentifier }
        directories = try VocalDirectories(fileManager: .default)
        PillPlacementMigration.run(defaults: defaults, displays: Self.attachedDisplays())
        preferences = Preferences(defaults: defaults)
        typingPrompt = TypingPrompt(permissions: permissions)
        takeStore = try TakeStore(root: directories.takes)
        let retention = preferences.retentionSetting
        let changes = HistoryChanges()
        historyChanges = changes
        history = try DictationHistory(directory: directories.history, clock: SystemClock(), retention: { retention.read() },
                                       onChange: { Task { @MainActor in changes.announce() } })
        try directories.excludeHistoryFromBackup()
        inserter = PasteboardInserter(source: ownBundleID, sleep: { try await Task.sleep(for: $0) })
        modelStore = ModelStore(root: directories.models)
        recorder = MicrophoneRecorder(input: preferences.selectedInputUID.map { .device(uid: $0) } ?? .systemDefault)
        transcriber = WarmTranscriber(store: modelStore)
        library = ModelLibrary(store: modelStore, transcriber: transcriber)
        frontmostTracker = FrontmostAppTracker(ownBundleID: ownBundleID)
        controller = DictationController(
            recorder: recorder, transcriber: transcriber, focus: frontmostTracker,
            inserter: inserter, history: history, secureInput: SecureEventInput(), store: takeStore, permissions: permissions, model: library,
            clock: SystemClock(), sleep: { try await Task.sleep(for: $0) })
        pill = PillViewModel(clock: SystemClock(), sleep: { try await Task.sleep(for: $0) }, labelHold: DictationController.noticeHold)
    }

    private static func attachedDisplays() -> [DisplayIdentity] {
        NSScreen.screens.map { DisplayIdentity(name: $0.localizedName, uuid: $0.displayUUID) }
    }
}
