import os
import TapeUI
import VocalAudio
import VocalCore

@MainActor
final class MicChoices {
    private static let log = Logger.vocal(.inputs)

    private let model: JCardPanelModel
    private let preferences: Preferences
    private let recorder: MicrophoneRecorder

    init(model: JCardPanelModel, preferences: Preferences, recorder: MicrophoneRecorder) {
        self.model = model
        self.preferences = preferences
        self.recorder = recorder
    }

    func refresh() {
        do {
            model.mics = try AudioInputs.available().map { MicChoice(id: $0.uid, name: $0.name) }
            model.selectedMicID = try preferences.selectedInputUID ?? AudioInputs.systemDefault()?.uid
        } catch {
            Self.log.error("Listing microphones failed: \(String(describing: error), privacy: .public)")
            model.mics = []
            model.selectedMicID = nil
        }
    }

    func select(_ uid: String) {
        preferences.selectedInputUID = uid
        recorder.selectInput(.device(uid: uid))
        refresh()
    }
}
