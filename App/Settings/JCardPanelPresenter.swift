import AppKit
import KeyboardShortcuts
import SwiftUI
import TapeUI
import VocalCore
import VocalSystem

@MainActor
final class JCardPanelPresenter {
    let model: JCardPanelModel
    private let micChoices: MicChoices
    private let clipboardAccess: ClipboardAccess
    private let recentDictations: RecentDictations

    init(recorder: MicrophoneRecorder, preferences: Preferences, history: DictationHistory, describer: HistoryRowDescriber,
         permissions: SystemPermissions, handoff: MenuBarHandoff) {
        let relay = WeakRelay<JCardPanelPresenter>()
        let model = JCardPanelModel(
            mics: [], selectedMicID: nil, recent: [], retention: preferences.retentionSetting.read(),
            clipboard: ClipboardAccess.initialAskState,
            shortcutRecorder: AnyView(KeyboardShortcuts.Recorder(for: .toggleDictation)),
            actions: JCardPanelActions(
                onSelectMic: { relay.target?.micChoices.select($0) },
                onTurnOnClipboard: { relay.target?.clipboardAccess.turnOn() },
                onOpenClipboardSettings: { relay.target?.clipboardAccess.openSettings() },
                onInsert: handoff.onInsert, onCopy: handoff.onCopy, onAllHistory: handoff.onAllHistory,
                onQuit: { NSApp.terminate(nil) }))
        self.model = model
        micChoices = MicChoices(model: model, preferences: preferences, recorder: recorder)
        clipboardAccess = ClipboardAccess(model: model, permissions: permissions)
        recentDictations = RecentDictations(model: model, dictations: history, describer: describer, retention: preferences.retentionSetting)
        relay.target = self
        refresh()
    }

    func refresh() {
        micChoices.refresh()
        clipboardAccess.refresh()
        refreshRecent()
    }

    func refreshRecent() {
        recentDictations.refresh()
    }
}
